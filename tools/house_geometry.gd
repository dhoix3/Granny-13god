class_name HouseGeometry
extends RefCounted

# Офлайн-строитель геометрии фиксированного дома.
# Используется ТОЛЬКО tools/bake_house.gd для запекания scenes/house.scn;
# в рантайме игры не загружается — игра грузит готовую сцену
# (scripts/house_world.gd). Материалы не назначаются: вместо этого каждый
# меш несёт метаданные "mat" с именем материала; профили качества
# применяются в рантайме (scripts/materials.gd, scripts/house_world.gd).

const WALL_H := 2.60

# Детализация запекается в полном объёме; профили качества меняют только
# материалы и тени в рантайме.
const DETAIL_FULL := true

# Не более 8 реальных OmniLight на этаж (лимит кластерного рендера на Android):
# остальные лампы — только светящиеся плафоны без источника света.
const MAX_REAL_LIGHTS := 8

var _sts: Dictionary = {}
var _web_tex: ImageTexture = null
var _box_shape: BoxShape3D = null


func build(levels_in: Array[LevelData]) -> Node3D:
	# Строит фиксированную геометрию дома из готовых LevelData (план).
	# Вызывается ТОЛЬКО офлайн-инструментом tools/bake_house.gd.
	var house := Node3D.new()
	house.name = "House"
	_box_shape = BoxShape3D.new()
	_box_shape.size = Vector3(1.0, WALL_H, 1.0)
	for i in levels_in.size():
		var lv := levels_in[i]
		var root := Node3D.new()
		root.name = "Level%d_%s" % [i, lv.name]
		root.position = lv.origin
		house.add_child(root)
		_build_shell(lv, root)
		_build_decos(lv, root)
		_build_lamps(lv, root)
		_build_webs(lv, root)
		_build_stairs(lv, root)
		_build_dressing(lv, root)
		_build_door_casings(lv, root)
	return house


func _st(mat_name: String) -> SurfaceTool:
	if not _sts.has(mat_name):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_sts[mat_name] = st
	return _sts[mat_name]


func _flush_surfaces(root: Node3D) -> void:
	for key in _sts.keys():
		var st: SurfaceTool = _sts[key]
		var mesh := st.commit()
		if mesh == null:
			continue
		var mi := MeshInstance3D.new()
		mi.name = "Shell_" + str(key)
		mi.mesh = mesh
		mi.set_meta("mat", str(key))
		root.add_child(mi)
	_sts.clear()


func _world_uv(p: Vector3, n: Vector3, s: float) -> Vector2:
	if absf(n.x) > 0.5:
		return Vector2(p.z, p.y) * s
	if absf(n.z) > 0.5:
		return Vector2(p.x, p.y) * s
	return Vector2(p.x, p.z) * s


func _uv_scale(mat_name: String) -> float:
	match mat_name:
		"wallpaper": return 1.00
		"panel": return 0.55
		"plaster": return 0.55
		"brick": return 0.55
		"tile": return 0.60
		"attic": return 0.55
		"ceiling": return 0.55
		"wood": return 0.50
		"concrete": return 0.50
	return 0.0


func _quad(st: SurfaceTool, p0: Vector3, u: Vector3, v: Vector3, n: Vector3, uv_scale := 0.0, ao: Array = [1.0, 1.0, 1.0, 1.0]) -> void:
	var p1 := p0 + v
	var p2 := p0 + u + v
	var p3 := p0 + u
	var uv0 := Vector2(0.0, 0.0)
	var uv1 := Vector2(0.0, 1.0)
	var uv2 := Vector2(1.0, 1.0)
	var uv3 := Vector2(1.0, 0.0)
	if uv_scale > 0.0:
		uv0 = _world_uv(p0, n, uv_scale)
		uv1 = _world_uv(p1, n, uv_scale)
		uv2 = _world_uv(p2, n, uv_scale)
		uv3 = _world_uv(p3, n, uv_scale)
	# Вершины: p0, p1 (низ), p2 (верх), p3 (низ) — AO запечена в цвет.
	_set_ao(st, ao[0])
	st.set_normal(n)
	st.set_uv(uv0)
	st.add_vertex(p0)
	_set_ao(st, ao[1])
	st.set_normal(n)
	st.set_uv(uv1)
	st.add_vertex(p1)
	_set_ao(st, ao[2])
	st.set_normal(n)
	st.set_uv(uv2)
	st.add_vertex(p2)
	_set_ao(st, ao[0])
	st.set_normal(n)
	st.set_uv(uv0)
	st.add_vertex(p0)
	_set_ao(st, ao[2])
	st.set_normal(n)
	st.set_uv(uv2)
	st.add_vertex(p2)
	_set_ao(st, ao[3])
	st.set_normal(n)
	st.set_uv(uv3)
	st.add_vertex(p3)


func _set_ao(st: SurfaceTool, v: float) -> void:
	v = clampf(float(v), 0.35, 1.0)
	st.set_color(Color(v, v, v))

# AO угла пола/потолка: темнее, если соседние плитки — стены.
# corner: 0..1 по каждой оси (какой угол плитки).


func _corner_ao(lv: LevelData, x: int, y: int, cx: int, cy: int, k: float) -> float:
	var cnt := 0
	for d in [Vector2i(cx - 1, cy - 1), Vector2i(cx - 1, cy), Vector2i(cx, cy - 1)]:
		var t := lv.get_tile(x + d.x, y + d.y)
		if LevelData.SOLID[t]:
			cnt += 1
	return 1.0 - k * float(cnt)


func _floor_ao(lv: LevelData, x: int, y: int, k: float) -> Array:
	return [
		_corner_ao(lv, x, y, 0, 0, k),
		_corner_ao(lv, x, y, 1, 0, k),
		_corner_ao(lv, x, y, 1, 1, k),
		_corner_ao(lv, x, y, 0, 1, k),
	]


func _tile_mat(t: int) -> String:
	match t:
		LevelData.WP: return "wallpaper"
		LevelData.PANEL: return "panel"
		LevelData.BRICK: return "brick"
		LevelData.WINDOW: return "window"
		LevelData.ATTIC: return "attic"
		LevelData.ATTICWOOD: return "beam"
		LevelData.TILEW: return "tile"
		LevelData.TOWELS: return "towel"
		LevelData.MIRROR: return "mirror"
		LevelData.CAGE: return "cage"
		LevelData.BEAM, LevelData.ATTICWOOD: return "beam"
		LevelData.GARAGE_DOOR: return "garage_door"
		LevelData.PORTRAIT: return "plaster"
		LevelData.PLASTER: return "plaster"
	return "plaster"


func _is_opening(t: int) -> bool:
	return t == LevelData.DOOR or t == LevelData.FRONT or t == LevelData.GARAGE_DOOR


func _build_shell(lv: LevelData, root: Node3D) -> void:
	var wall_body := StaticBody3D.new()
	wall_body.name = "WallCollision"
	root.add_child(wall_body)
	var floor_body := StaticBody3D.new()
	floor_body.name = "FloorCollision"
	root.add_child(floor_body)
	# визуальная плоскость пола/потолка: чердак чуть выше перекрытия дома,
	# подвал — чуть ниже (чтобы соседние плоскости не мерцали друг о друга)
	var floor_y := 0.015 if lv.id == 1 else 0.0
	var ceil_y := WALL_H - 0.015 if lv.id == 3 else WALL_H

	for y in lv.h:
		for x in lv.w:
			var t := lv.get_tile(x, y)
			var opening := _is_opening(t)
			if not LevelData.SOLID[t] or opening:
				# пол: шахты лестниц (HOLE) остаются открытыми — там ступени
				if t != LevelData.HOLE:
					var fmat := _floor_name(t, lv.id)
					var fs := _st(fmat)
					_quad(fs, Vector3(x, floor_y, y), Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3.UP, _uv_scale(fmat), _floor_ao(lv, x, y, 0.12))
				# потолок: в шахтах открыт (сквозной проём на соседний этаж)
				if t != LevelData.HOLE:
					var cs := _st("ceiling")
					_quad(cs, Vector3(x, ceil_y, y), Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3.DOWN, _uv_scale("ceiling"), _floor_ao(lv, x, y, 0.10))
				# плинтусы по периметру комнат (жилые этажи)
				if lv.id <= 1:
					_build_skirting(lv, x, y, t, floor_y)
			if LevelData.SOLID[t] and not opening:
				var mat := _tile_mat(t)
				var st := _st(mat)
				# стены: тёмнее у пола (контактная тень), светлее у потолка
				var wall_ao := [0.70, 0.85, 0.85, 0.70]
				var us := _uv_scale(mat)
				if not LevelData.SOLID[lv.get_tile(x, y - 1)] or _is_opening(lv.get_tile(x, y - 1)):
					_quad(st, Vector3(x + 1, 0, y), Vector3(-1, 0, 0), Vector3(0, WALL_H, 0), Vector3(0, 0, -1), us, wall_ao)
				if not LevelData.SOLID[lv.get_tile(x, y + 1)] or _is_opening(lv.get_tile(x, y + 1)):
					_quad(st, Vector3(x, 0, y + 1), Vector3(1, 0, 0), Vector3(0, WALL_H, 0), Vector3(0, 0, 1), us, wall_ao)
				if not LevelData.SOLID[lv.get_tile(x - 1, y)] or _is_opening(lv.get_tile(x - 1, y)):
					_quad(st, Vector3(x, 0, y), Vector3(0, 0, 1), Vector3(0, WALL_H, 0), Vector3(-1, 0, 0), us, wall_ao)
				if not LevelData.SOLID[lv.get_tile(x + 1, y)] or _is_opening(lv.get_tile(x + 1, y)):
					_quad(st, Vector3(x + 1, 0, y + 1), Vector3(0, 0, -1), Vector3(0, WALL_H, 0), Vector3(1, 0, 0), us, wall_ao)
				# collision
				var cs2 := CollisionShape3D.new()
				cs2.shape = _box_shape
				cs2.position = Vector3(x + 0.5, WALL_H * 0.5, y + 0.5)
				wall_body.add_child(cs2)
				# оконные рамы, подоконники и перемычка
				_build_window_trim(lv, x, y, t)
			if t == LevelData.DOOR:
				_build_door(lv, root, x, y, false, wall_body)
			elif t == LevelData.FRONT:
				_build_door(lv, root, x, y, true, wall_body)
			elif t == LevelData.GARAGE_DOOR:
				_build_garage(lv, root, x, y, wall_body)
	# коллизия пола: плиты-прямоугольники с вырезами под шахты лестниц
	_build_floor_slabs(lv, floor_body, floor_y)
	# перемычки над сквозными проёмами в крайних стенах (проход в пристройку)
	_build_lintels(lv, root, wall_body)
	_flush_surfaces(root)


# Плинтус: тёмная деревянная полоса вдоль стены на краю плитки пола.
func _build_skirting(lv: LevelData, x: int, y: int, t: int, floor_y: float) -> void:
	if t == LevelData.HOLE:
		return
	var sk := _st("wood_dark")
	var h := 0.09
	var d := 0.035
	var dirs := [
		[Vector3(0, 0, -1), Vector3(x, floor_y, y - 0.0 + d * 0.5), Vector3(1, 0, 0)],
		[Vector3(0, 0, 1), Vector3(x, floor_y, y + 1 - d * 0.5), Vector3(1, 0, 0)],
		[Vector3(-1, 0, 0), Vector3(x + d * 0.5, floor_y, y), Vector3(0, 0, 1)],
		[Vector3(1, 0, 0), Vector3(x + 1 - d * 0.5, floor_y, y), Vector3(0, 0, 1)],
	]
	for dd in dirs:
		var n: Vector3 = dd[0]
		var nx := int(n.x)
		var ny := int(n.z)
		var nt := lv.get_tile(x + nx, y + ny)
		# стена, но не проём (у дверей своя коробка)
		if LevelData.SOLID[nt] and not _is_opening(nt) and nt != LevelData.WINDOW:
			_quad(sk, dd[1], dd[2], Vector3(0, h, 0), n)


# Рамы, переплёт и подоконник окна (текстура окна остаётся на стене).
func _build_window_trim(lv: LevelData, x: int, y: int, t: int) -> void:
	if t != LevelData.WINDOW:
		return
	var tr := _st("wood_light")
	var faces := [
		[Vector3(0, 0, -1), Vector3(x, 0, y)],
		[Vector3(0, 0, 1), Vector3(x, 0, y + 1)],
		[Vector3(-1, 0, 0), Vector3(x, 0, y)],
		[Vector3(1, 0, 0), Vector3(x + 1, 0, y)],
	]
	for f in faces:
		var n: Vector3 = f[0]
		var nx := int(n.x)
		var nz := int(n.z)
		var nt := lv.get_tile(x + nx, y + nz)
		if LevelData.SOLID[nt] and not _is_opening(nt):
			continue
		# плоскость стены + выступ 0.02 в комнату
		var p := Vector3(f[1]) + n * 0.02
		var u := Vector3(1, 0, 0) if absf(n.z) > 0.5 else Vector3(0, 0, 1)
		# светящееся ночное стекло в проёме (чуть глубже рамы)
		var gs := _st("window_glass")
		var gp := p + (Vector3(0.05, 0.30, 0) if absf(n.z) > 0.5 else Vector3(0, 0.30, 0.05))
		_quad(gs, gp, u * 0.90, Vector3(0, 2.00, 0), n)
		# низ (подоконник выступает), верх, боковины, переплёт
		_quad(tr, p + Vector3(0.04, 0, 0) if absf(n.z) > 0.5 else p + Vector3(0, 0, 0.04), u, Vector3(0, 0.28, 0), n)
		var sill := p + (Vector3(0, 0.30, 0))
		var su := u * 0.92
		var so := n * 0.07  # подоконник выступает В комнату (по нормали)
		_quad(tr, sill + (Vector3(0.04, 0, 0) if absf(n.z) > 0.5 else Vector3(0, 0, 0.04)) + so, su, Vector3(0, 0.05, 0), n)
		_quad(tr, p + Vector3(0.04, 2.32, 0) if absf(n.z) > 0.5 else p + Vector3(0, 0, 2.32), u, Vector3(0, 0.28, 0), n)
		if absf(n.z) > 0.5:
			_quad(tr, p + Vector3(0.04, 0.28, 0), Vector3(0.06, 0, 0), Vector3(0, 2.04, 0), n)
			_quad(tr, p + Vector3(0.90, 0.28, 0), Vector3(0.06, 0, 0), Vector3(0, 2.04, 0), n)
			_quad(tr, p + Vector3(0.47, 0.28, 0), Vector3(0.05, 0, 0), Vector3(0, 2.04, 0), n)
			_quad(tr, p + Vector3(0.04, 1.26, 0), Vector3(0.92, 0, 0), Vector3(0, 0.05, 0), n)
		else:
			_quad(tr, p + Vector3(0, 0.28, 0.04), Vector3(0, 0, 0.06), Vector3(0, 2.04, 0), n)
			_quad(tr, p + Vector3(0, 0.28, 0.90), Vector3(0, 0, 0.06), Vector3(0, 2.04, 0), n)
			_quad(tr, p + Vector3(0, 0.28, 0.47), Vector3(0, 0, 0.05), Vector3(0, 2.04, 0), n)
			_quad(tr, p + Vector3(0, 1.26, 0.04), Vector3(0, 0, 0.92), Vector3(0, 0.05, 0), n)


# Коллизия пола: жадное разбиение на прямоугольники с вырезом шахт лестниц.
func _build_floor_slabs(lv: LevelData, floor_body: StaticBody3D, floor_y: float) -> void:
	var free_grid := []
	for y in lv.h:
		var row := []
		for x in lv.w:
			var t := lv.get_tile(x, y)
			# пол есть под всем, что не стена; дверные проёмы ОБЯЗАТЕЛЬНО
			# с полом (иначе сквозь порог провал на соседний этаж),
			# шахты лестниц (HOLE) — открытые
			row.append((not LevelData.SOLID[t] or _is_opening(t)) and t != LevelData.HOLE)
		free_grid.append(row)
	var covered := {}
	for y in lv.h:
		var x := 0
		while x < lv.w:
			if not free_grid[y][x] or covered.has(Vector2i(x, y)):
				x += 1
				continue
			var x1 := x
			while x1 + 1 < lv.w and free_grid[y][x1 + 1] and not covered.has(Vector2i(x1 + 1, y)):
				x1 += 1
			var y1 := y
			while y1 + 1 < lv.h:
				var ok := true
				for xx in range(x, x1 + 1):
					if not free_grid[y1 + 1][xx] or covered.has(Vector2i(xx, y1 + 1)):
						ok = false
						break
				if not ok:
					break
				y1 += 1
			for yy in range(y, y1 + 1):
				for xx in range(x, x1 + 1):
					covered[Vector2i(xx, yy)] = true
			var shape := BoxShape3D.new()
			shape.size = Vector3(float(x1 - x + 1), 0.10, float(y1 - y + 1))
			var cs := CollisionShape3D.new()
			cs.shape = shape
			cs.position = Vector3(float(x + x1 + 1) * 0.5, floor_y - 0.05, float(y + y1 + 1) * 0.5)
			floor_body.add_child(cs)
			x = x1 + 1


# Перемычка над сквозным проёмом в крайней стене (проход в пристройку).
func _build_lintels(lv: LevelData, root: Node3D, wall_body: StaticBody3D) -> void:
	for y in lv.h:
		for x in lv.w:
			var t := lv.get_tile(x, y)
			if LevelData.SOLID[t] or _is_opening(t) or t == LevelData.HOLE:
				continue
			# проём только в крайних колоннах/рядах сетки
			if x != 0 and x != lv.w - 1 and y != 0 and y != lv.h - 1:
				continue
			var sn := lv.get_tile(x, y - 1)
			var ss := lv.get_tile(x, y + 1)
			if LevelData.SOLID[sn] and LevelData.SOLID[ss]:
				_add_lintel(root, wall_body, x, y)
				_box(root, Vector3(1.04, WALL_H - 2.08, 0.30), Vector3(x + 0.5, 2.08 + (WALL_H - 2.08) * 0.5, y + 0.5), "wood_dark")
			elif LevelData.SOLID[lv.get_tile(x - 1, y)] and LevelData.SOLID[lv.get_tile(x + 1, y)]:
				_add_lintel(root, wall_body, x, y)
				_box(root, Vector3(0.30, WALL_H - 2.08, 1.04), Vector3(x + 0.5, 2.08 + (WALL_H - 2.08) * 0.5, y + 0.5), "wood_dark")

func _add_lintel(root: Node3D, wall_body: StaticBody3D, x: int, y: int) -> void:
	var lintel := StaticBody3D.new()
	root.add_child(lintel)
	var lshape := BoxShape3D.new()
	lshape.size = Vector3(1.0, WALL_H - 2.08, 1.0)
	var lcs := CollisionShape3D.new()
	lcs.shape = lshape
	lcs.position = Vector3(x + 0.5, 2.08 + (WALL_H - 2.08) * 0.5, y + 0.5)
	lintel.add_child(lcs)


# ---------------------------------------------------------------- лестницы
# Настоящие лестницы: ступени с геометрией, наклонный коллайдер-пандус
# (плавный подъём без ступенчатых толчков), косоуры и поручни. Игрок и
# Гренни физически проходят этажи — телепортов нет (game.gd/granny.gd).

func _build_stairs(lv: LevelData, root: Node3D) -> void:
	for s in HousePlan.PLAN["stairs"]:
		var from_lv := int(s["from_lv"])
		var to_lv := int(s["to_lv"])
		# строим ТОЛЬКО на этаже низа марша: геометрия одна, в мировых
		# координатах она проходит сквозь оба перекрытия
		if from_lv != lv.id:
			continue
		var hole: Array = s["hole_from"]
		if hole.is_empty():
			continue  # дверная связь (пристройка) — проём с дверью и перемычкой
		var wf: Array = s["w_from"]
		var wt: Array = s["w_to"]
		var rise := float(s["rise"])
		var run := float(s["run"])
		# ЛОКАЛЬНЫЕ координаты корня уровня: пол текущего этажа = 0,
		# соседний этаж = +2.6 (чердак) или -2.6 (подвал)
		var dy := 0.0
		if to_lv == 1 or from_lv == 1:
			dy = HousePlan.FLOOR_H
		elif to_lv == 3 or from_lv == 3:
			dy = -HousePlan.FLOOR_H
		var y_bottom := minf(0.0, dy)
		var y_top := maxf(0.0, dy)
		var wx0 := float(wf[0])
		var wz := float(wf[1])
		var wx1 := float(wt[0])
		# низ и верх марша по тому, какой этаж ниже
		var bottom_x := wx0 if dy > 0.0 else wx1
		var top_x := wx1 if dy > 0.0 else wx0
		var n := maxi(2, int(ceil(absf(rise) / 0.19)))
		var tread := run / float(n)
		var riser := rise / float(n)
		# ступени: сплошные блоки от базы лестницы + проступь. Визуал опущен
		# на ~0.12 м ниже плоскости хода: ходьба идёт по невидимому пандусу
		# (гладко, без упора в вертикальные грани ступеней), а геометрия
		# ступеней остаётся настоящей и видимой.
		var vis_drop := 0.15
		for i in n:
			var top_y := y_bottom + absf(riser) * float(i + 1)
			var cx := bottom_x + (top_x - bottom_x) * (float(i) + 0.5) / float(n)
			var vis_top := top_y - vis_drop
			_box(root, Vector3(tread + 0.03, absf(vis_top - y_bottom), 0.96), Vector3(cx, (y_bottom + vis_top) * 0.5, wz), "wood_dark")
		# косоуры (наклонные боковины марша)
		var flen := sqrt(run * run + rise * rise)
		var ang := atan2(absf(rise), run)
		var mid := Vector3((bottom_x + top_x) * 0.5, (y_bottom + y_top) * 0.5, wz)
		var slope_sign := 1.0 if top_x > bottom_x else -1.0
		for side in [-0.50, 0.50]:
			var st2 := _box(root, Vector3(flen + 0.10, 0.34, 0.05), mid + Vector3(0, 0.06, side), "wood_dark")
			st2.rotation.z = ang * slope_sign
		# пандус-коллайдер: верхняя грань проходит через кромки ступеней,
		# концы заподлицо с полом низа (0.0) и полом верха (dy):
		#   центр по Y = dy/2 - (толщина/2)/cos(ang), длина ровно flen
		var ramp := StaticBody3D.new()
		ramp.name = "StairRamp_%s" % str(s["id"])
		root.add_child(ramp)
		var rs := BoxShape3D.new()
		rs.size = Vector3(flen, 0.12, 0.96)
		var rc := CollisionShape3D.new()
		rc.shape = rs
		rc.transform = Transform3D(Basis(Vector3(0, 0, 1), ang * slope_sign),
			Vector3((bottom_x + top_x) * 0.5, rise * 0.5 - 0.06 / cos(ang), wz))
		ramp.add_child(rc)
		# поручень вдоль открытой (южной) стороны марша — у лестниц на
		# чердак и в подвал (северная сторона — стена)
		if lv.id == 0:
			var hr := _box(root, Vector3(flen * 0.94, 0.06, 0.06), mid + Vector3(0, 0.62, 0.44), "wood_light")
			hr.rotation.z = ang * slope_sign
			var rb := StaticBody3D.new()
			root.add_child(rb)
			var rs2 := BoxShape3D.new()
			rs2.size = Vector3(flen * 0.94, 0.80, 0.06)
			var rc2 := CollisionShape3D.new()
			rc2.shape = rs2
			rc2.transform = Transform3D(Basis(Vector3(0, 0, 1), ang * slope_sign), mid + Vector3(0, 0.42, 0.44))
			rb.add_child(rc2)

# Плоские поручни по краям проёмов (из плана: "rails").
func _build_rails(lv: LevelData, root: Node3D) -> void:
	var idx := 0
	for r in HousePlan.PLAN["rails"]:
		if int(r["lv"]) != lv.id:
			idx += 1
			continue
		var a: Array = r["from"]
		var b: Array = r["to"]
		var p0 := Vector3(float(a[0]), 0.0, float(a[1]))
		var p1 := Vector3(float(b[0]), 0.0, float(b[1]))
		var seg := p1 - p0
		var len := seg.length()
		if len < 0.05:
			idx += 1
			continue
		var mid := (p0 + p1) * 0.5
		var along := seg.normalized()
		var body := StaticBody3D.new()
		body.name = "Rail_%d_%d" % [lv.id, idx]
		root.add_child(body)
		var shape := BoxShape3D.new()
		shape.size = Vector3(len if absf(along.x) > 0.5 else 0.06, 0.90, 0.06 if absf(along.x) > 0.5 else len)
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.position = mid + Vector3(0, 0.45, 0)
		body.add_child(cs)
		# поручень и стойки
		var hb := Vector3(len, 0.055, 0.075) if absf(along.x) > 0.5 else Vector3(0.075, 0.055, len)
		_box(root, hb, mid + Vector3(0, 0.86, 0), "wood_light")
		var nposts := maxi(2, int(round(len / 1.1)) + 1)
		for i in nposts:
			var t := float(i) / float(nposts - 1)
			var pp := p0 + seg * t
			_box(root, Vector3(0.06, 0.86, 0.06), pp + Vector3(0, 0.43, 0), "wood_dark")
		idx += 1

func _floor_name(t: int, level_id: int) -> String:
	if t == LevelData.RUG:
		return "rug"
	if t == LevelData.HOLE:
		return "hole"
	if level_id == 0:
		if t == LevelData.TILEW:
			return "tile"
		return "wood"
	if level_id == 1:
		return "attic"
	if level_id == 2 or level_id == 3:
		return "concrete"
	return "wood"


func _door_axis(lv: LevelData, x: int, y: int) -> String:
	var sx := LevelData.SOLID[lv.get_tile(x - 1, y)] and LevelData.SOLID[lv.get_tile(x + 1, y)]
	var sz := LevelData.SOLID[lv.get_tile(x, y - 1)] and LevelData.SOLID[lv.get_tile(x, y + 1)]
	if sz and not sx:
		return "z"
	return "x"


func _build_door(lv: LevelData, root: Node3D, x: int, y: int, front: bool, wall_body: StaticBody3D) -> void:
	var door := lv.door_at(x, y)
	if door == null:
		push_error("bake: дверь (%d,%d) отсутствует в плане" % [x, y])
		return
	var axis := _door_axis(lv, x, y)
	var pivot := Node3D.new()
	pivot.name = "Door_%d_%d" % [x, y]
	pivot.set_meta("axis", axis)
	root.add_child(pivot)
	var body := StaticBody3D.new()
	pivot.add_child(body)
	var shape := BoxShape3D.new()
	var leaf: MeshInstance3D
	var mat_name := "front_door" if front else "door"
	if axis == "x":
		pivot.position = Vector3(x + 0.04, 0, y + 0.5)
		var bm := BoxMesh.new()
		bm.size = Vector3(0.92, 2.06, 0.07)
		leaf = MeshInstance3D.new()
		leaf.mesh = bm
		leaf.set_meta("mat", mat_name)
		leaf.position = Vector3(0.46, 1.03, 0)
		pivot.add_child(leaf)
		shape.size = Vector3(0.92, 2.06, 0.07)
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.position = Vector3(0.46, 1.03, 0)
		body.add_child(cs)
		# Panels and a brass knob on the leaf.
		for side in [-1.0, 1.0]:
			for py in [-0.32, 0.34]:
				_box(leaf, Vector3(0.58, 0.50, 0.02), Vector3(0, py, side * 0.045), "wood_light")
			_box(leaf, Vector3(0.055, 0.055, 0.055), Vector3(0.33, 0.0, side * 0.055), "brass")
		# frame (stays in place while the leaf swings)
		_box(root, Vector3(0.09, 2.10, 0.16), Vector3(x + 0.02, 1.05, y + 0.5), "wood_dark")
		_box(root, Vector3(0.09, 2.10, 0.16), Vector3(x + 0.98, 1.05, y + 0.5), "wood_dark")
		_box(root, Vector3(1.05, 0.09, 0.16), Vector3(x + 0.5, 2.10, y + 0.5), "wood_dark")
	else:
		pivot.position = Vector3(x + 0.5, 0, y + 0.04)
		var bm := BoxMesh.new()
		bm.size = Vector3(0.07, 2.06, 0.92)
		leaf = MeshInstance3D.new()
		leaf.mesh = bm
		leaf.set_meta("mat", mat_name)
		leaf.position = Vector3(0, 1.03, 0.46)
		pivot.add_child(leaf)
		shape.size = Vector3(0.07, 2.06, 0.92)
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.position = Vector3(0, 1.03, 0.46)
		body.add_child(cs)
		for side in [-1.0, 1.0]:
			for py in [-0.32, 0.34]:
				_box(leaf, Vector3(0.02, 0.50, 0.58), Vector3(side * 0.045, py, 0), "wood_light")
			_box(leaf, Vector3(0.055, 0.055, 0.055), Vector3(side * 0.055, 0.0, 0.33), "brass")
		_box(root, Vector3(0.14, 2.08, 0.06), Vector3(x + 0.5, 1.04, y + 0.02), "wood_dark")
		_box(root, Vector3(0.14, 2.08, 0.06), Vector3(x + 0.5, 1.04, y + 0.98), "wood_dark")
		_box(root, Vector3(0.14, 0.08, 1.0), Vector3(x + 0.5, 2.08, y + 0.5), "wood_dark")
	# lintel above the opening
	var lintel := StaticBody3D.new()
	root.add_child(lintel)
	var lshape := BoxShape3D.new()
	lshape.size = Vector3(1.0, WALL_H - 2.08, 1.0)
	var lcs := CollisionShape3D.new()
	lcs.shape = lshape
	lcs.position = Vector3(x + 0.5, 2.08 + (WALL_H - 2.08) * 0.5, y + 0.5)
	lintel.add_child(lcs)
	_box(root, Vector3(1.0, WALL_H - 2.08, 1.0), Vector3(x + 0.5, 2.08 + (WALL_H - 2.08) * 0.5, y + 0.5), "plaster")
	if front:
		# три навесных замка на внутренней стороне двери
		for i in 3:
			var lm := _box(leaf, Vector3(0.10, 0.13, 0.08), Vector3(0.78, 1.45 - i * 0.24, -0.06), "lock")
			lm.name = "Lock_%d" % i


func _build_garage(lv: LevelData, root: Node3D, x: int, y: int, _wall_body: StaticBody3D) -> void:
	if root.find_child("GarageDoor", true, false) != null:
		return
	# ворота: центр и ширина по непрерывной полосе плит GARAGE_DOOR
	var min_x := x
	var max_x := x
	while lv.get_tile(min_x - 1, y) == LevelData.GARAGE_DOOR:
		min_x -= 1
	while lv.get_tile(max_x + 1, y) == LevelData.GARAGE_DOOR:
		max_x += 1
	var span := float(max_x - min_x + 1)
	var cx := float(min_x) + span * 0.5
	var gn := Node3D.new()
	gn.name = "GarageDoor"
	gn.position = Vector3(cx, 0, y + 0.5)
	root.add_child(gn)
	var bm := BoxMesh.new()
	bm.size = Vector3(span, WALL_H, 0.14)
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.set_meta("mat", "garage_door")
	mi.position = Vector3(0, WALL_H * 0.5, 0)
	gn.add_child(mi)
	var stripes := int(span * 2.0)
	for i in stripes:
		_box(gn, Vector3(span - 0.1, 0.05, 0.17), Vector3(0, 0.25 + i * 0.42, 0), "metal")
	var body := StaticBody3D.new()
	gn.add_child(body)
	var shape := BoxShape3D.new()
	shape.size = Vector3(span, WALL_H, 0.14)
	var gs := CollisionShape3D.new()
	gs.name = "GarageCollider"
	gs.shape = shape
	gs.position = Vector3(0, WALL_H * 0.5, 0)
	body.add_child(gs)

# Люки и лестницы: деревянная окантовка проёма и ступени, уходящие в темноту.


func _front_dir(rot: int) -> Vector3:
	match rot % 4:
		0: return Vector3(0, 0, -1)
		1: return Vector3(-1, 0, 0)
		2: return Vector3(0, 0, 1)
	return Vector3(1, 0, 0)


func _rot_yaw(rot: int) -> float:
	# поворот узла, при котором локальный −z смотрит в сторону _front_dir(rot)
	match rot % 4:
		0: return 0.0
		1: return PI * 0.5
		2: return PI
	return -PI * 0.5


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat_name: String, rot = 0.0) -> MeshInstance3D:
	# rot: float — поворот вокруг Y; Vector3 — полный эйлер (аудит C1)
	var bm := BoxMesh.new()
	bm.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.set_meta("mat", mat_name)
	mi.position = pos
	if typeof(rot) == TYPE_VECTOR3:
		mi.rotation = rot
	else:
		mi.rotation.y = float(rot)
	parent.add_child(mi)
	return mi


func _cyl(parent: Node3D, radius: float, height: float, pos: Vector3, mat_name: String, rot_x = 0.0, rot_z = 0.0) -> MeshInstance3D:
	# rot_x: float — наклон вокруг X (плюс rot_z вокруг Z); Vector3 — полный эйлер
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 14
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.set_meta("mat", mat_name)
	mi.position = pos
	if typeof(rot_x) == TYPE_VECTOR3:
		mi.rotation = rot_x
	else:
		mi.rotation.x = rot_x
		mi.rotation.z = rot_z
	parent.add_child(mi)
	return mi


func _front_panel(parent: Node3D, _d: LevelData.Deco, width: float, height: float, y: float, dist: float, mat_name: String) -> MeshInstance3D:
	# узел уже повёрнут: лицевая панель всегда на локальной −z стороне
	return _box(parent, Vector3(width, height, 0.045), Vector3(0, y, -dist), mat_name)


func _deco_height(d: LevelData.Deco) -> float:
	if d.is_car:
		return 1.35
	if d.is_cradle:
		return 0.65
	match d.kind:
		0: return 0.78
		1: return 0.80
		2: return 0.98
		3: return 0.66
		24: return 0.95
		25: return 0.85
		26: return 0.50
		27: return 0.88
		28: return 2.45
		29: return 1.10
		4: return 0.88
		5: return 2.05
		6: return 0.95
		7: return 1.80
		8: return 0.94
		9: return 1.85
		10: return 1.18
		11: return 0.96
		12: return 0.62
		13: return 0.80
		14: return 0.34
		15: return 1.86
		16: return 0.16
		17: return 1.75
		18: return 1.75
		19: return 1.52
		21: return 0.60
		22: return 0.84
	return 0.8


func _build_decos(lv: LevelData, root: Node3D) -> void:
	var body := StaticBody3D.new()
	body.name = "DecoCollision"
	root.add_child(body)
	for d in lv.decos:
		var n := Node3D.new()
		n.name = "Deco_%s" % d.name
		n.position = Vector3(d.x, 0, d.y)
		# rot — настоящий поворот: модели строятся «лицом в локальный −z»
		n.rotation.y = _rot_yaw(d.rot)
		root.add_child(n)
		if d.is_car:
			_build_car(n, d)
		elif d.is_cradle:
			_build_cradle(n, d)
		else:
			_build_furn(n, d)
		if d.solid:
			var h := _deco_height(d)
			var cy := h * 0.5
			if d.kind == 13:
				cy = 1.65
			elif d.kind == 14:
				cy = 0.78
			elif d.kind == 16:
				cy = 0.08
			elif d.kind == 21:
				cy = 0.30
			elif d.kind == 22:
				cy = 0.42
			var shape := BoxShape3D.new()
			# нечётный rot: rx/ry меняются мировыми осями (как у AI-навигации)
			if d.rot % 2 == 1:
				shape.size = Vector3(d.ry * 2.0, h, d.rx * 2.0)
			else:
				shape.size = Vector3(d.rx * 2.0, h, d.ry * 2.0)
			var cs := CollisionShape3D.new()
			cs.shape = shape
			cs.position = Vector3(d.x, cy, d.y)
			body.add_child(cs)


func _leg(n: Node3D, x: float, z: float, h: float, r: float, mat: String) -> void:
	# точёная ножка: пята, ствол, шейка, сапожок (аудит C1)
	_cyl(n, r * 1.45, 0.05, Vector3(x, 0.025, z), mat)
	_cyl(n, r * 0.55, h * 0.55, Vector3(x, 0.05 + h * 0.275, z), mat)
	_cyl(n, r * 0.95, h * 0.22, Vector3(x, 0.05 + h * 0.66, z), mat)
	_cyl(n, r * 0.30, h * 0.14, Vector3(x, 0.05 + h * 0.86, z), mat)
	_cyl(n, r * 1.10, 0.04, Vector3(x, h - 0.02, z), mat)


func _molding(n: Node3D, w: float, y: float, dep: float, mat: String, over := 0.03) -> void:
	# трёхслойный карниз/пояс по периметру корпуса
	for i in 3:
		var o := over * (3 - i) * 0.34
		var th := 0.028
		_box(n, Vector3(w + o * 2.0, th, dep + o * 2.0), Vector3(0, y + i * th, 0), mat)


func _plinth(n: Node3D, w: float, dep: float, mat: String) -> void:
	# цоколь: утопленная тёмная база под корпусом
	_box(n, Vector3(w * 0.90, 0.09, dep * 0.90), Vector3(0, 0.045, 0), mat)


func _door_panel(n: Node3D, cx: float, cy: float, pw: float, ph: float, z: float, mat: String) -> void:
	# филёнка: рамка + утопленное тёмное поле (z — фронтальная плоскость, −z)
	_box(n, Vector3(pw, ph, 0.02), Vector3(cx, cy, z), mat)
	_box(n, Vector3(pw - 0.10, ph - 0.10, 0.015), Vector3(cx, cy, z + 0.012), "black")


func _build_furn(n: Node3D, d: LevelData.Deco) -> void:
	# Все модели строятся в ЛОКАЛЬНЫХ осях узла: front = −z (узел повёрнут
	# по rot в _build_decos), w = rx*2 вдоль x, dep = ry*2 вдоль z.
	# Переписано по аудиту C1: никаких голых коробов там, где предмет узнаваем.
	var w := d.rx * 2.0
	var dep := d.ry * 2.0
	match d.kind:
		0: # bed: точёные стойки, царги, матрас, бельё, две подушки
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					_leg(n, sx * (w * 0.5 - 0.09), sz * (dep * 0.5 - 0.09), 0.30, 0.042, "wood_dark")
			_box(n, Vector3(w, 0.09, 0.05), Vector3(0, 0.34, dep * 0.5 - 0.05), "wood_dark")
			_box(n, Vector3(w, 0.09, 0.05), Vector3(0, 0.34, -dep * 0.5 + 0.05), "wood_dark")
			_box(n, Vector3(0.05, 0.09, dep), Vector3(-w * 0.5 + 0.05, 0.34, 0), "wood_dark")
			_box(n, Vector3(0.05, 0.09, dep), Vector3(w * 0.5 - 0.05, 0.34, 0), "wood_dark")
			_box(n, Vector3(w - 0.16, 0.04, dep - 0.12), Vector3(0, 0.30, 0), "wood_light")
			_box(n, Vector3(w - 0.10, 0.16, dep - 0.08), Vector3(0, 0.40, 0), "mattress")
			_box(n, Vector3(w - 0.06, 0.03, dep - 0.06), Vector3(0, 0.495, 0), "paper")
			_box(n, Vector3(w - 0.06, 0.07, dep * 0.60), Vector3(0, 0.53, dep * 0.17), "fabric_green")
			for i in 2:
				_box(n, Vector3(0.10, 0.12, dep * 0.38), Vector3(-w * 0.5 + 0.17, 0.52, (i - 0.5) * dep * 0.42), "towel")
			_box(n, Vector3(0.07, 0.52, dep), Vector3(-w * 0.5 + 0.05, 0.58, 0), "wood_dark")
			_box(n, Vector3(0.07, 0.34, dep), Vector3(w * 0.5 - 0.05, 0.49, 0), "wood_dark")
		1: # table: точёные ножки, царга по периметру
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					_leg(n, sx * (w * 0.5 - 0.10), sz * (dep * 0.5 - 0.10), 0.74, 0.038, "wood_dark")
			_box(n, Vector3(w, 0.06, dep), Vector3(0, 0.77, 0), "wood_light")
			_box(n, Vector3(w - 0.12, 0.10, 0.03), Vector3(0, 0.70, dep * 0.5 - 0.07), "wood_dark")
			_box(n, Vector3(w - 0.12, 0.10, 0.03), Vector3(0, 0.70, -dep * 0.5 + 0.07), "wood_dark")
			_box(n, Vector3(0.03, 0.10, dep - 0.12), Vector3(-w * 0.5 + 0.07, 0.70, 0), "wood_dark")
			_box(n, Vector3(0.03, 0.10, dep - 0.12), Vector3(w * 0.5 - 0.07, 0.70, 0), "wood_dark")
		2: # sofa: каркас, отдельные подушки сиденья и спинки
			_box(n, Vector3(w, 0.28, dep), Vector3(0, 0.16, 0), "fabric_green")
			_box(n, Vector3(w, 0.60, 0.18), Vector3(0, 0.62, dep * 0.5 - 0.09), "fabric_green")
			_box(n, Vector3(0.18, 0.40, dep - 0.18), Vector3(-w * 0.5 + 0.09, 0.50, 0), "fabric_green")
			_box(n, Vector3(0.18, 0.40, dep - 0.18), Vector3(w * 0.5 - 0.09, 0.50, 0), "fabric_green")
			var seg_w := (w - 0.42) / 3.0
			for i in 3:
				var cw := seg_w - 0.03
				var cx := -w * 0.5 + 0.21 + seg_w * i + cw * 0.5
				_box(n, Vector3(cw, 0.14, dep * 0.62), Vector3(cx, 0.37, -dep * 0.10), "fabric_green")
				_box(n, Vector3(cw, 0.34, 0.12), Vector3(cx, 0.58, dep * 0.5 - 0.22), "fabric_blue" if i == 1 else "fabric_green")
		3: # crate / chest: ремни, замок, планки по рёбрам
			_box(n, Vector3(w, 0.52, dep), Vector3(0, 0.28, 0), "wood_dark")
			_box(n, Vector3(w + 0.03, 0.08, dep + 0.03), Vector3(0, 0.58, 0), "wood_light")
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					_box(n, Vector3(0.06, 0.54, 0.06), Vector3(sx * (w * 0.5 - 0.03), 0.28, sz * (dep * 0.5 - 0.03)), "wood_light")
			for i in 3:
				_box(n, Vector3(w + 0.02, 0.035, 0.04), Vector3(0, 0.15 + i * 0.14, -(dep * 0.5 + 0.01)), "wood_light")
			_box(n, Vector3(0.12, 0.10, 0.05), Vector3(0, 0.50, -(dep * 0.5 + 0.02)), "lock")
		4: # desk / workbench: столешница, точёные опоры, тумба с ящиками
			_plinth(n, w, dep, "wood_dark")
			_box(n, Vector3(w, 0.10, dep), Vector3(0, 0.82, 0), "wood_light")
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					_leg(n, sx * (w * 0.5 - 0.09), sz * (dep * 0.5 - 0.09), 0.77, 0.040, "wood_dark")
			_box(n, Vector3(w * 0.42, 0.58, dep * 0.84), Vector3(w * 0.24, 0.53, 0), "wood_dark")
			_front_panel(n, d, w * 0.34, 0.18, 0.66, dep * 0.5 + 0.02, "wood_light")
			_front_panel(n, d, w * 0.34, 0.18, 0.42, dep * 0.5 + 0.02, "wood_light")
		5: # wardrobe: карниз, цоколь, филёнчатые дверцы, ручки
			_box(n, Vector3(w, 1.98, dep), Vector3(0, 0.99, 0), "wood_dark")
			_molding(n, w + 0.06, 1.96, dep + 0.06, "wood_dark")
			_plinth(n, w + 0.04, dep + 0.04, "wood_dark")
			for i in 2:
				var wside := -1.0 if i == 0 else 1.0
				_door_panel(n, wside * w * 0.22, 1.00, w * 0.42, 1.62, -(dep * 0.5 + 0.025), "wood_light")
				_box(n, Vector3(0.035, 0.22, 0.035), Vector3(wside * w * 0.08, 1.00, -(dep * 0.5 + 0.06)), "brass")
		6: # dresser: карниз, три ящика с латунными ручками
			_box(n, Vector3(w, 0.86, dep), Vector3(0, 0.45, 0), "wood_dark")
			_molding(n, w + 0.04, 0.86, dep + 0.04, "wood_dark")
			_plinth(n, w + 0.02, dep + 0.02, "wood_dark")
			for i in 3:
				_front_panel(n, d, w * 0.84, 0.20, 0.22 + i * 0.23, dep * 0.5 + 0.02, "wood_light")
				_box(n, Vector3(0.12, 0.035, 0.035), Vector3(0, 0.22 + i * 0.23, -(dep * 0.5 + 0.05)), "brass")
		7: # fridge: две двери, скоба-ручка, зазор между дверями
			_box(n, Vector3(w, 1.72, dep), Vector3(0, 0.88, 0), "white")
			_front_panel(n, d, w * 0.90, 0.62, 1.40, dep * 0.5 + 0.02, "white")
			_front_panel(n, d, w * 0.90, 0.98, 0.55, dep * 0.5 + 0.02, "white")
			_box(n, Vector3(0.04, 0.42, 0.04), Vector3(w * 0.38, 1.20, -(dep * 0.5 + 0.05)), "metal")
			_box(n, Vector3(0.04, 0.66, 0.04), Vector3(w * 0.38, 0.42, -(dep * 0.5 + 0.05)), "metal")
		8: # stove: плита с конфорками и решётками, духовка с ручкой
			_box(n, Vector3(w, 0.88, dep), Vector3(0, 0.46, 0), "white")
			_box(n, Vector3(w, 0.05, dep), Vector3(0, 0.91, 0), "black")
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					_cyl(n, 0.085, 0.02, Vector3(sx * w * 0.24, 0.935, sz * dep * 0.24), "metal")
					_box(n, Vector3(0.17, 0.015, 0.028), Vector3(sx * w * 0.24, 0.948, sz * dep * 0.24), "black")
					_box(n, Vector3(0.028, 0.015, 0.17), Vector3(sx * w * 0.24, 0.948, sz * dep * 0.24), "black")
			_front_panel(n, d, w * 0.78, 0.42, 0.42, dep * 0.5 + 0.02, "black")
			_front_panel(n, d, w * 0.70, 0.05, 0.72, dep * 0.5 + 0.03, "metal")
		9: # shelf: задник +з, полки, книги разных цветов и высот
			_box(n, Vector3(w, 1.80, 0.06), Vector3(0, 0.92, dep * 0.5 - 0.03), "wood_dark")
			_box(n, Vector3(0.06, 1.80, dep), Vector3(-w * 0.5 + 0.03, 0.92, 0), "wood_dark")
			_box(n, Vector3(0.06, 1.80, dep), Vector3(w * 0.5 - 0.03, 0.92, 0), "wood_dark")
			for i in 5:
				_box(n, Vector3(w - 0.08, 0.05, dep - 0.04), Vector3(0, 0.22 + i * 0.36, 0), "wood_light")
				if i < 4:
					for b in 5:
						var bw := 0.055
						var bh := 0.22 + fmod(float(b * 7 + i * 3), 0.08)
						var colors := ["fabric_red", "fabric_green", "fabric_blue", "paper", "red"]
						_box(n, Vector3(bw, bh, dep * 0.62), Vector3(-w * 0.36 + b * w * 0.16, 0.27 + i * 0.36 + bh * 0.5, 0), colors[(b + i) % colors.size()])
		10: # CRT TV: тумба, ступенчатый корпус, выпуклый экран, ручки
			_box(n, Vector3(w, 0.42, dep), Vector3(0, 0.24, 0), "wood_dark")
			_box(n, Vector3(w * 0.62, 0.40, dep * 0.34), Vector3(0, 0.78, dep * 0.20), "black")
			_box(n, Vector3(w * 0.78, 0.52, dep * 0.30), Vector3(0, 0.78, 0), "black")
			_box(n, Vector3(w * 0.82, 0.56, dep * 0.22), Vector3(0, 0.78, -dep * 0.14), "black")
			_front_panel(n, d, w * 0.64, 0.42, 0.78, dep * 0.26, "screen")
			for i in 3:
				_cyl(n, 0.018, 0.03, Vector3(w * 0.28 - i * 0.06, 0.98, -(dep * 0.14 + 0.02)), "brass", PI * 0.5, 0)
		11: # chair: точёные ножки, спинка сзади
			_box(n, Vector3(w, 0.07, dep), Vector3(0, 0.46, 0), "wood_light")
			_box(n, Vector3(w, 0.58, 0.06), Vector3(0, 0.75, dep * 0.5 - 0.04), "wood_dark")
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					_leg(n, sx * (w * 0.5 - 0.06), sz * (dep * 0.5 - 0.06), 0.45, 0.026, "wood_dark")
		12: # nightstand: ящик, ручка, настольная лампа (база/стержень/абажур)
			_box(n, Vector3(w, 0.55, dep), Vector3(0, 0.28, 0), "wood_dark")
			_front_panel(n, d, w * 0.78, 0.18, 0.32, dep * 0.5 + 0.02, "wood_light")
			_box(n, Vector3(0.10, 0.035, 0.035), Vector3(0, 0.32, -(dep * 0.5 + 0.05)), "brass")
			_cyl(n, 0.09, 0.03, Vector3(0, 0.595, 0), "wood_dark")
			_cyl(n, 0.022, 0.16, Vector3(0, 0.69, 0), "brass")
			_cyl(n, 0.11, 0.14, Vector3(0, 0.84, 0), "lamp")
		13: # hanging cabinet: корпус, филёнчатые дверцы, ручки
			_box(n, Vector3(w, 0.72, dep), Vector3(0, 1.55, 0), "wood_dark")
			for i in 2:
				var hside := -1.0 if i == 0 else 1.0
				_door_panel(n, hside * w * 0.22, 1.55, w * 0.42, 0.58, -(dep * 0.5 + 0.025), "wood_light")
				_box(n, Vector3(0.04, 0.20, 0.04), Vector3(hside * w * 0.08, 1.55, -(dep * 0.5 + 0.06)), "brass")
		14: # pot: корпус, ручки, крышка с кнопкой (стоит на плите)
			_cyl(n, minf(w, dep) * 0.48, 0.26, Vector3(0, 1.04, 0), "metal")
			_box(n, Vector3(0.03, 0.03, 0.16), Vector3(-w * 0.48, 1.10, 0), "metal")
			_box(n, Vector3(0.03, 0.03, 0.16), Vector3(w * 0.48, 1.10, 0), "metal")
			_cyl(n, minf(w, dep) * 0.44, 0.03, Vector3(0, 1.185, 0), "metal")
			_cyl(n, 0.025, 0.05, Vector3(0, 1.225, 0), "black")
			_cyl(n, 0.06, 0.30, Vector3(0.12, 1.32, 0), "black", 0, 0.6)
		15: # coat rack: база, стойка, 4 крюка, навершие
			_cyl(n, 0.22, 0.05, Vector3(0, 0.025, 0), "wood_dark")
			_cyl(n, 0.045, 1.75, Vector3(0, 0.88, 0), "wood_dark")
			_cyl(n, 0.05, 0.06, Vector3(0, 1.785, 0), "wood_dark")
			for i in 4:
				var ra := i * PI * 0.5
				_box(n, Vector3(0.03, 0.03, 0.34), Vector3(cos(ra) * 0.16, 1.68, sin(ra) * 0.16), "brass", ra)
		16: # shoes: две пары, носки чуть врозь
			for i in 4:
				var shoe_yaw := -0.10 if i % 2 == 0 else 0.10
				_box(n, Vector3(0.12, 0.10, 0.32), Vector3(-w * 0.4 + (i % 2) * w * 0.55, 0.06, -dep * 0.15 + (i / 2) * dep * 0.45), "black", Vector3(0, shoe_yaw, 0))
		17, 18: # floor lamp: база, точёная стойка, абажур, свет
			_cyl(n, 0.24, 0.05, Vector3(0, 0.03, 0), "metal")
			_cyl(n, 0.035, 1.55, Vector3(0, 0.78, 0), "metal")
			_cyl(n, 0.28, 0.32, Vector3(0, 1.62, 0), "lamp")
			var fl := OmniLight3D.new()
			fl.position = Vector3(0, 1.55, 0)
			fl.light_color = Color(1.0, 0.72, 0.38)
			fl.light_energy = 0.9
			fl.omni_range = 4.5
			fl.shadow_enabled = false
			n.add_child(fl)
		19: # fireplace: портал, арка, подина, мантель, угли, свет
			_box(n, Vector3(w, 1.42, dep), Vector3(0, 0.71, 0), "brick")
			_molding(n, w + 0.06, 1.47, dep + 0.06, "wood_dark")
			_box(n, Vector3(w * 0.62, WALL_H - 1.52, dep * 0.62), Vector3(0, 1.52 + (WALL_H - 1.52) * 0.5, 0), "brick")
			_front_panel(n, d, w * 0.62, 0.80, 0.44, dep * 0.5 + 0.01, "hole")
			_cyl(n, w * 0.31, 0.05, Vector3(0, 0.85, -(dep * 0.5 + 0.015)), "brick", PI * 0.5, 0)
			_box(n, Vector3(w + 0.10, 0.03, 0.30), Vector3(0, 0.015, -(dep * 0.5 + 0.14)), "brick")
			var embers := _front_panel(n, d, w * 0.46, 0.05, 0.13, dep * 0.5 - 0.10, "ember")
			embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if DETAIL_FULL:
				var glow := OmniLight3D.new()
				glow.position = Vector3(0, 0.35, -0.2)
				glow.light_color = Color(1.0, 0.45, 0.16)
				glow.light_energy = 0.8
				glow.omni_range = 2.6
				glow.shadow_enabled = false
				n.add_child(glow)
			for i in 5:
				var fa := float(i) * 1.3
				_box(n, Vector3(0.10, 0.07, 0.10), Vector3(cos(fa) * w * 0.14, 0.16 + fmod(fa, 0.05), -sin(fa) * dep * 0.14), "charcoal", fa)
		21: # bathtub: купель с бортами, латунные лапки, смеситель
			_box(n, Vector3(w, 0.55, dep), Vector3(0, 0.30, 0), "white")
			_box(n, Vector3(w - 0.14, 0.10, dep - 0.14), Vector3(0, 0.50, 0), "hole")
			_box(n, Vector3(w + 0.04, 0.05, dep + 0.04), Vector3(0, 0.565, 0), "white")
			_box(n, Vector3(w * 0.5, 0.05, dep * 0.62), Vector3(0, 0.595, 0), "hole")
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					_cyl(n, 0.045, 0.05, Vector3(sx * (w * 0.5 - 0.08), 0.025, sz * (dep * 0.5 - 0.08)), "brass")
					_cyl(n, 0.020, 0.05, Vector3(sx * (w * 0.5 - 0.08), 0.075, sz * (dep * 0.5 - 0.08)), "brass")
			_cyl(n, 0.025, 0.26, Vector3(-(w * 0.5 - 0.10), 0.68, dep * 0.5 - 0.10), "brass")
			_box(n, Vector3(0.025, 0.025, 0.16), Vector3(-(w * 0.5 - 0.10), 0.80, dep * 0.5 - 0.18), "brass")
		22: # toilet: бачок с кнопкой, чаша и сиденье к передней стороне
			var tw := w * 0.9
			_box(n, Vector3(tw, 0.42, 0.22), Vector3(0, 0.62, dep * 0.5 - 0.12), "white")
			_box(n, Vector3(0.10, 0.02, 0.06), Vector3(0, 0.845, dep * 0.5 - 0.12), "metal")
			_box(n, Vector3(tw, 0.30, dep * 0.36), Vector3(0, 0.15, 0), "white")
			_cyl(n, minf(w, dep) * 0.42, 0.07, Vector3(0, 0.42, -dep * 0.10), "white")
			_cyl(n, minf(w, dep) * 0.30, 0.02, Vector3(0, 0.46, -dep * 0.10), "hole")
		24: # kitchen counter with sink: тумба, столешница, мойка, смеситель
			_box(n, Vector3(w, 0.86, dep), Vector3(0, 0.45, 0), "wood_dark")
			_box(n, Vector3(w + 0.04, 0.06, dep + 0.04), Vector3(0, 0.915, 0), "tile")
			_front_panel(n, d, w * 0.42, 0.66, 0.44, dep * 0.5 + 0.02, "wood_light")
			_front_panel(n, d, w * 0.42, 0.66, 0.44, dep * 0.5 + 0.024, "wood_light")
			_box(n, Vector3(w * 0.38, 0.05, dep * 0.55), Vector3(-w * 0.22, 0.925, 0), "metal")
			_box(n, Vector3(w * 0.30, 0.03, dep * 0.42), Vector3(-w * 0.22, 0.945, 0), "hole")
			_cyl(n, 0.022, 0.26, Vector3(-w * 0.22, 1.05, dep * 0.5 - 0.10), "brass")
			_box(n, Vector3(0.025, 0.025, 0.18), Vector3(-w * 0.22, 1.17, dep * 0.5 - 0.20), "brass")
		25: # armchair: компактное кресло с подлокотниками
			_box(n, Vector3(w, 0.36, dep), Vector3(0, 0.22, 0), "fabric_red")
			_box(n, Vector3(w, 0.55, 0.16), Vector3(0, 0.55, dep * 0.5 - 0.08), "fabric_red")
			_box(n, Vector3(0.14, 0.52, dep), Vector3(-w * 0.5 + 0.07, 0.48, 0), "fabric_red")
			_box(n, Vector3(0.14, 0.52, dep), Vector3(w * 0.5 - 0.07, 0.48, 0), "fabric_red")
			_box(n, Vector3(w - 0.28, 0.12, dep * 0.62), Vector3(0, 0.48, -dep * 0.10), "paper")
		26: # coffee table: столик с нижней полкой и журналом
			_box(n, Vector3(w, 0.06, dep), Vector3(0, 0.44, 0), "wood_light")
			_box(n, Vector3(w - 0.14, 0.04, dep - 0.14), Vector3(0, 0.20, 0), "wood_dark")
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					_box(n, Vector3(0.06, 0.42, 0.06), Vector3(sx * (w * 0.5 - 0.08), 0.21, sz * (dep * 0.5 - 0.08)), "wood_dark")
			_box(n, Vector3(w * 0.30, 0.03, dep * 0.45), Vector3(w * 0.18, 0.50, 0), "paper")
		27: # washing machine: корпус, люк-кольцо, панель, вентили
			_box(n, Vector3(w, 0.84, dep), Vector3(0, 0.44, 0), "white")
			_box(n, Vector3(w * 0.92, 0.10, dep * 0.30), Vector3(0, 0.80, -dep * 0.28), "black")
			_cyl(n, minf(w, dep) * 0.30, 0.05, Vector3(0, 0.40, -(dep * 0.5 + 0.01)), "glass", PI * 0.5, 0)
			_cyl(n, minf(w, dep) * 0.30, 0.02, Vector3(0, 0.40, -(dep * 0.5 - 0.01)), "hole", PI * 0.5, 0)
			for i in 2:
				_cyl(n, 0.025, 0.03, Vector3(-w * 0.2 + i * w * 0.24, 0.80, -(dep * 0.5 + 0.01)), "brass", PI * 0.5, 0)
		28: # boiler: бак, труба к потолку, два патрубка, люк
			_cyl(n, minf(w, dep) * 0.80, 1.50, Vector3(0, 0.78, 0), "metal")
			_cyl(n, 0.045, 1.00, Vector3(0, 1.95, 0), "metal")
			_front_panel(n, d, w * 0.5, 0.30, 0.45, dep * 0.5 + 0.02, "black")
			_cyl(n, 0.014, 0.10, Vector3(w * 0.3, 1.35, 0), "brass", 0, PI * 0.5)
			_cyl(n, 0.014, 0.10, Vector3(-w * 0.3, 1.15, 0), "brass", 0, PI * 0.5)
		29: # plant: поддон, горшок, ствол, две сферы листвы
			_cyl(n, minf(w, dep) * 0.55, 0.05, Vector3(0, 0.025, 0), "wood_dark")
			_cyl(n, minf(w, dep) * 0.62, 0.26, Vector3(0, 0.16, 0), "brick")
			_cyl(n, 0.030, 0.42, Vector3(0, 0.46, 0), "wood_dark")
			var leaf1 := SphereMesh.new()
			leaf1.radius = minf(w, dep) * 0.62
			leaf1.height = minf(w, dep) * 1.1
			var lm := MeshInstance3D.new()
			lm.mesh = leaf1
			lm.position = Vector3(0, 0.80, 0)
			lm.scale = Vector3(1.0, 0.85, 1.0)
			lm.set_meta("mat", "fabric_green")
			n.add_child(lm)
			var leaf2 := SphereMesh.new()
			leaf2.radius = minf(w, dep) * 0.40
			leaf2.height = minf(w, dep) * 0.7
			var lm2 := MeshInstance3D.new()
			lm2.mesh = leaf2
			lm2.position = Vector3(w * 0.18, 1.00, -dep * 0.10)
			lm2.set_meta("mat", "fabric_green")
			n.add_child(lm2)
		30: # curtain: карниз и полотна — у грани тайла, примыкающей к
			# стене/окну (локальный +z = сторона стены при любом rot)
			_cyl(n, 0.016, w + 0.16, Vector3(0, 2.28, 0.44), "brass", 0, PI * 0.5)
			for side in [-1.0, 1.0]:
				for seg in 3:
					var segx: float = side * (w * 0.5 - 0.10 - seg * w * 0.11)
					var shade := "fabric_red" if seg % 2 == 0 else "towel"
					_box(n, Vector3(w * 0.13, 2.18, 0.035), Vector3(segx, 1.17, 0.43), shade, Vector3(0, side * seg * 0.10, 0))
			_box(n, Vector3(0.06, 0.04, 0.05), Vector3(-w * 0.42, 1.30, 0.43), "brass")
			_box(n, Vector3(0.06, 0.04, 0.05), Vector3(w * 0.42, 1.30, 0.43), "brass")
		31: # picture: рама у стены (локальный +z), полотно лицом в комнату
			_box(n, Vector3(w, 0.62, 0.055), Vector3(0, 1.52, 0.45), "wood_dark")
			_box(n, Vector3(w - 0.09, 0.53, 0.02), Vector3(0, 1.52, 0.415), "paper")
			var canvas := MeshInstance3D.new()
			var qm := PlaneMesh.new()
			qm.size = Vector2(w - 0.17, 0.45)
			canvas.mesh = qm
			canvas.position = Vector3(0, 1.52, 0.412)
			canvas.rotation = Vector3(PI * 0.5, PI, 0)
			canvas.set_meta("mat", "painting")
			n.add_child(canvas)
		32: # stain: тёмное пятно-декаль на полу (следы времени)
			var sm2 := MeshInstance3D.new()
			var sq := PlaneMesh.new()
			sq.size = Vector2(maxf(w, 0.5), maxf(dep, 0.5))
			sm2.mesh = sq
			sm2.position = Vector3(0, 0.022, 0)
			sm2.rotation = Vector3(-PI * 0.5, 0, fmod(float(d.x * 13.0), 2.4))
			sm2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sm2.set_meta("mat", "stain")
			n.add_child(sm2)


func _build_car(n: Node3D, _d: LevelData.Deco) -> void:
	# Body and chassis.
	_box(n, Vector3(4.1, 0.52, 1.68), Vector3(0, 0.58, 0), "car")
	_box(n, Vector3(4.16, 0.14, 1.74), Vector3(0, 0.40, 0), "black")
	# Cabin: red pillars and roof, with dark glass let into the sides.
	_box(n, Vector3(2.25, 0.58, 1.52), Vector3(-0.15, 1.02, 0), "car")
	_box(n, Vector3(2.05, 0.08, 1.40), Vector3(-0.15, 1.34, 0), "car")
	_box(n, Vector3(1.95, 0.36, 0.035), Vector3(-0.15, 1.14, 0.765), "car_glass")
	_box(n, Vector3(1.95, 0.36, 0.035), Vector3(-0.15, 1.14, -0.765), "car_glass")
	_box(n, Vector3(0.035, 0.36, 1.30), Vector3(0.93, 1.14, 0), "car_glass")
	_box(n, Vector3(0.035, 0.36, 1.30), Vector3(-1.23, 1.14, 0), "car_glass")
	# Hood, bumpers, lights and wheels.
	_box(n, Vector3(0.55, 0.08, 1.55), Vector3(1.72, 0.88, 0), "car")
	_box(n, Vector3(0.16, 0.20, 1.72), Vector3(2.05, 0.52, 0), "metal")
	_box(n, Vector3(0.16, 0.20, 1.72), Vector3(-2.05, 0.52, 0), "metal")
	for i in 2:
		_cyl(n, 0.09, 0.05, Vector3(1.96, 0.72, -0.52 + i * 1.04), "lamp", 0, PI * 0.5)
	for sx in [-1.35, 1.35]:
		for sz in [-0.86, 0.86]:
			_cyl(n, 0.31, 0.20, Vector3(sx, 0.34, sz), "black", PI * 0.5, 0)
			_cyl(n, 0.15, 0.22, Vector3(sx, 0.34, sz), "metal", PI * 0.5, 0)
	_box(n, Vector3(0.05, 0.16, 0.10), Vector3(-2.0, 0.62, 0.62), "red")
	_box(n, Vector3(0.05, 0.16, 0.10), Vector3(-2.0, 0.62, -0.62), "red")


func _build_cradle(n: Node3D, d: LevelData.Deco) -> void:
	var w := d.rx * 2.0
	var dep := d.ry * 2.0
	_box(n, Vector3(w, 0.32, dep), Vector3(0, 0.45, 0), "wood_light")
	_box(n, Vector3(w * 0.92, 0.10, dep * 0.86), Vector3(0, 0.66, 0), "mattress")
	for sx in [-1.0, 1.0]:
		_cyl(n, 0.05, w, Vector3(0, 0.14, sx * dep * 0.32), "wood_dark", 0, PI * 0.5)
	_box(n, Vector3(0.08, 0.55, dep), Vector3(-w * 0.46, 0.70, 0), "wood_light")
	_box(n, Vector3(0.08, 0.55, dep), Vector3(w * 0.46, 0.70, 0), "wood_light")
	_box(n, Vector3(0.08, 0.45, dep), Vector3(0, 0.80, -dep * 0.46), "wood_light")

# ------------------------------------------------------------------ lamps, traps, webs, spiders


func _web_texture() -> ImageTexture:
	if _web_tex != null:
		return _web_tex
	var s := 256
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Vector2(s * 0.5, s * 0.5)
	for i in 16:
		var a := float(i) / 16.0 * TAU
		for r in range(8, 126):
			var x := int(c.x + cos(a) * r)
			var y := int(c.y + sin(a) * r)
			for oy in 2:
				for ox in 2:
					if x + ox >= 0 and y + oy >= 0 and x + ox < s and y + oy < s:
						img.set_pixel(x + ox, y + oy, Color(0.82, 0.84, 0.82, 0.34))
	for ring in [28, 52, 76, 100, 122]:
		for i in 360:
			var a := float(i) / 360.0 * TAU
			var x := int(c.x + cos(a) * ring)
			var y := int(c.y + sin(a) * ring)
			for oy in 2:
				for ox in 2:
					if x + ox >= 0 and y + oy >= 0 and x + ox < s and y + oy < s:
						img.set_pixel(x + ox, y + oy, Color(0.76, 0.78, 0.76, 0.26))
	_web_tex = ImageTexture.create_from_image(img)
	return _web_tex


func _build_webs(lv: LevelData, root: Node3D) -> void:
	for w in lv.webs:
		var quad := QuadMesh.new()
		quad.size = Vector2(w.size.x, w.size.y)
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		var m := StandardMaterial3D.new()
		m.albedo_texture = _web_texture()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color(1, 1, 1, 0.58)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		mi.material_override = m
		mi.set_meta("web", true)  # материал запечён целиком, рантайм не меняет его
		mi.position = Vector3(w.position.x + w.size.x * 0.5, 0.03, w.position.y + w.size.y * 0.5)
		mi.rotation.x = -PI * 0.5
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)


func _build_lamps(lv: LevelData, root: Node3D) -> void:
	var real := 0
	for p in lv.lamps:
		var pos := Vector3(p.x, p.y, p.z)
		var bulb := _cyl(root, 0.055, 0.10, pos, "lamp")
		bulb.rotation = Vector3.ZERO
		_cyl(root, 0.012, maxf(0.05, WALL_H - p.y), Vector3(p.x, (WALL_H + p.y) * 0.5, p.z), "black")
		var shade := _cyl(root, 0.18, 0.10, Vector3(p.x, p.y + 0.09, p.z), "metal")
		shade.rotation = Vector3.ZERO
		# на мобильном рендере число источников на объект ограничено:
		# часть ламп — «выгоревшие», только плафон (атмосферно и дёшево)
		var flicker := false
		if real < MAX_REAL_LIGHTS:
			real += 1
			flicker = real == 1 or real == 5
			var light := OmniLight3D.new()
			light.position = Vector3(p.x, p.y - 0.08, p.z)
			light.light_color = Color(1.0, 0.74, 0.42)
			light.light_energy = 2.4
			light.omni_range = 8.5
			light.omni_attenuation = 1.15
			light.shadow_enabled = false
			light.shadow_bias = 0.04
			light.set_meta("flicker", flicker)
			root.add_child(light)

# --- АРХИТЕКТУРНЫЙ ДРЕССИНГ ЭТАЖЕЙ (аудит C4): конструктивные детали,
# которые делают чердак/подвал/гараж «настоящими» помещениями ---
func _build_dressing(lv: LevelData, root: Node3D) -> void:
	match lv.id:
		1: # чердак: стропила под потолком, стойки с раскосами, висящая лампа
			for i in 5:
				var rx := 3.0 + i * 4.2
				if rx > lv.w - 2.0:
					continue
				_box(root, Vector3(0.16, 0.20, lv.h - 2.0), Vector3(rx, WALL_H - 0.14, lv.h * 0.5), "beam")
			for i in 3:
				var px := 4.5 + i * 7.0
				var pz := 3.5 + i * 5.5
				if px > lv.w - 2.0 or pz > lv.h - 2.0:
					continue
				_box(root, Vector3(0.14, WALL_H, 0.14), Vector3(px, WALL_H * 0.5, pz), "beam")
				_box(root, Vector3(0.10, 0.10, 1.30), Vector3(px, WALL_H - 0.75, pz + 0.6), "beam", 0.6)
				_box(root, Vector3(0.10, 0.10, 1.30), Vector3(px, WALL_H - 0.75, pz - 0.6), "beam", -0.6)
			_cyl(root, 0.012, 0.7, Vector3(10.0, WALL_H - 0.35, 12.5), "black")
			_cyl(root, 0.05, 0.10, Vector3(10.0, WALL_H - 0.72, 12.5), "lamp")
		3: # паучий подвал: трубы под потолком, кирпичные столбы, трап
			for i in 3:
				_cyl(root, 0.055, lv.w - 2.0, Vector3(lv.w * 0.5, 2.35 - i * 0.12, 2.5 + i * 5.0), "metal", 0, PI * 0.5)
			_cyl(root, 0.05, 1.6, Vector3(2.5, 2.05, 12.5), "metal")
			for i in 2:
				var cx2 := 5.0 + i * 9.0
				var cz2 := 9.0 + i * 3.0
				if cx2 < lv.w - 1.0 and cz2 < lv.h - 1.0:
					_cyl(root, 0.16, WALL_H, Vector3(cx2, WALL_H * 0.5, cz2), "brick")
			_box(root, Vector3(0.55, 0.02, 0.55), Vector3(16.5, 0.012, 9.5), "black")
			for i in 5:
				_box(root, Vector3(0.02, 0.02, 0.55), Vector3(16.28 + i * 0.11, 0.022, 9.5), "metal")
		2: # гараж: стенд с инструментом, полка с банками, стопка шин
			_box(root, Vector3(0.04, 1.10, 2.20), Vector3(0.55, 1.55, 8.0), "panel")
			for i in 5:
				_box(root, Vector3(0.05, 0.22, 0.05), Vector3(0.60, 1.75, 7.2 + i * 0.38), "metal")
				_box(root, Vector3(0.06, 0.16, 0.12), Vector3(0.62, 1.25, 7.1 + i * 0.42), "metal")
			_box(root, Vector3(1.60, 0.04, 0.42), Vector3(3.4, 1.62, 12.6), "wood_dark")
			for i in 3:
				_cyl(root, 0.10, 0.18, Vector3(2.9 + i * 0.30, 1.73, 12.6), "glass")
			for i in 4:
				_cyl(root, 0.34, 0.20, Vector3(5.5, 0.12 + i * 0.19, 3.2), "black")


# --- НАЛИЧНИКИ ДВЕРНЫХ ПРОЁМОВ (аудит C5): тонкие планки по лицам стены
# вокруг проёма; не пересекаются с полотном (оно качается внутри шахты) ---
func _build_door_casings(lv: LevelData, root: Node3D) -> void:
	var ch := 2.20
	for y in lv.h:
		for x in lv.w:
			var t := lv.get_tile(x, y)
			if t != LevelData.DOOR and t != LevelData.FRONT:
				continue
			var axis := _door_axis(lv, x, y)
			if axis == "x":
				# стена идёт вдоль x: лица в плоскостях z=y и z=y+1
				for zf in [y + 0.045, y + 0.955]:
					_box(root, Vector3(1.14, 0.09, 0.02), Vector3(x + 0.5, 2.14, zf), "wood_light")
					_box(root, Vector3(0.055, ch, 0.02), Vector3(x + 0.035, ch * 0.5, zf), "wood_light")
					_box(root, Vector3(0.055, ch, 0.02), Vector3(x + 0.965, ch * 0.5, zf), "wood_light")
			else:
				# стена идёт вдоль z: лица в плоскостях x=x и x=x+1
				for xf in [x + 0.045, x + 0.955]:
					_box(root, Vector3(0.02, 0.09, 1.14), Vector3(xf, 2.14, y + 0.5), "wood_light")
					_box(root, Vector3(0.02, ch, 0.055), Vector3(xf, ch * 0.5, y + 0.035), "wood_light")
					_box(root, Vector3(0.02, ch, 0.055), Vector3(xf, ch * 0.5, y + 0.965), "wood_light")
