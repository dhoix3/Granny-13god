class_name SaveSystem
extends RefCounted

# Сохранения прогресса. Автосейв при смене дня + 3 ручных слота.
# Формат: user://saves/<slot>.json (JSON с блоком meta и блоком state).
# Мир игры детерминирован (фиксированный seed), поэтому сохраняется только
# изменяемое состояние: инвентарь, замки, обысканные контейнеры, двери,
# капканы, позиция/параметры актёров, счётчики.

const SAVE_DIR := "user://saves"
const AUTO := "auto"
const SLOTS: Array[String] = ["slot1", "slot2", "slot3"]
const ALL_SLOTS: Array[String] = [AUTO, "slot1", "slot2", "slot3"]
const VERSION := 2

class SlotMeta:
	var slot := ""
	var exists := false
	var diff_name := ""
	var diff_index := 1
	var day := 1
	var max_days := 5
	var locks := 0
	var play_time := 0.0
	var saved_unix := 0

static func _slot_path(slot: String) -> String:
	return SAVE_DIR + "/" + slot + ".json"

# --- строгая валидация полей сейва: повреждённые/чужие типы не роняют
# игру — берётся значение по умолчанию, диапазоны зажимаются ---
static func _d(v) -> Dictionary:
	return v if typeof(v) == TYPE_DICTIONARY else {}

static func _arr(v) -> Array:
	return v if typeof(v) == TYPE_ARRAY else []

static func _iv(v, def: int, lo: int, hi: int) -> int:
	var t := typeof(v)
	if t == TYPE_INT or t == TYPE_FLOAT:
		return clampi(int(v), lo, hi)
	if t == TYPE_STRING and str(v).is_valid_int():
		return clampi(int(v), lo, hi)
	return clampi(def, lo, hi)

static func _fv(v, def: float, lo: float, hi: float) -> float:
	var t := typeof(v)
	if t == TYPE_INT or t == TYPE_FLOAT:
		return clampf(float(v), lo, hi)
	if t == TYPE_STRING and str(v).is_valid_float():
		return clampf(float(v), lo, hi)
	return clampf(def, lo, hi)

static func _bv(v, def: bool) -> bool:
	return bool(v) if typeof(v) == TYPE_BOOL else def

static func slot_label(slot: String) -> String:
	match slot:
		AUTO: return "АВТОСОХРАНЕНИЕ"
		"slot1": return "СЛОТ 1"
		"slot2": return "СЛОТ 2"
		"slot3": return "СЛОТ 3"
	return slot

static func read_meta(slot: String) -> SlotMeta:
	var m := SlotMeta.new()
	m.slot = slot
	var f := FileAccess.open(_slot_path(slot), FileAccess.READ)
	if f == null:
		return m
	var data = _parse_json(f.get_as_text())
	f.close()
	if typeof(data) != TYPE_DICTIONARY:
		return m
	var meta = data.get("meta")
	if typeof(meta) != TYPE_DICTIONARY:
		return m
	m.exists = true
	m.diff_name = str(meta.get("diff_name", ""))
	m.diff_index = _iv(meta.get("diff_index", 1), 1, 0, 2)
	m.day = _iv(meta.get("day", 1), 1, 1, 99)
	m.max_days = _iv(meta.get("max_days", 5), 5, 1, 99)
	m.locks = _iv(meta.get("locks", 0), 0, 0, 4)
	m.play_time = _fv(meta.get("play_time", 0.0), 0.0, 0.0, 1000000.0)
	m.saved_unix = _iv(meta.get("saved_unix", 0), 0, 0, 4102444800)
	return m

static func read_all_metas() -> Array[SlotMeta]:
	var out: Array[SlotMeta] = []
	for s in ALL_SLOTS:
		out.append(read_meta(s))
	return out

static func has_any_save() -> bool:
	for m in read_all_metas():
		if m.exists:
			return true
	return false

static func latest_slot() -> String:
	var best := ""
	var best_time := -1
	for m in read_all_metas():
		if m.exists and m.saved_unix > best_time:
			best_time = m.saved_unix
			best = m.slot
	return best

static func save_run(game: GrannyGame, slot: String) -> bool:
	if game.world == null or game.world.levels.is_empty():
		return false
	var dir := DirAccess.open("user://")
	if dir == null:
		return false
	dir.make_dir_recursive(SAVE_DIR.trim_prefix("user://"))

	var state := {}
	state["version"] = VERSION
	state["diff_index"] = game.diff_index
	state["day"] = game.day
	state["max_days"] = game.max_days
	state["play_time"] = game.play_time
	state["deaths"] = game.deaths
	state["held_item"] = int(game.held_item)
	state["dart_ammo"] = int(game.dart_ammo)
	state["locks"] = game.locks.duplicate()
	state["lock4"] = game.lock4
	state["car_key_installed"] = game.car_key_installed
	state["car_battery_installed"] = game.car_battery_installed
	state["photo_taken"] = game.photo_taken
	state["garage_open"] = game.world.garage_open

	var p := game.player
	var plv: LevelData = game.world.levels[p.level]
	var pp: Vector3 = p.global_position - plv.origin
	state["held_fx"] = game.held_fx_used
	state["player"] = {
		"level": p.level, "x": pp.x, "y": pp.z, "h": pp.y, "angle": p.angle, "pitch": p.pitch,
		"health": p.health, "stamina": p.stamina, "battery": p.battery,
		"flashlight_on": p.flashlight_on, "crouch": p.crouch, "hidden": p.hidden,
		"hide_x": (p.hide_spot.x if p.hidden and p.hide_spot != null else -1),
		"hide_y": (p.hide_spot.y if p.hidden and p.hide_spot != null else -1),
	}
	var gr := game.granny
	# Гренни в середине лестничного марша: сохраняем её у БЛИЖАЙШЕГО
	# конца марша в логическом этаже этого конца (иначе высота Y терялась
	# и она «возвращалась» в воздух над полом). FSM сама продолжит путь
	# (stair_wish сохраняется).
	if gr.state == GrannyAI.CLIMB and gr.stair_stage == 1:
		var mlv: LevelData = game.world.levels[gr.level]
		var sdx := gr.stair_b.x - gr.stair_a.x
		var sdz := gr.stair_b.y - gr.stair_a.y
		var slen := Vector2(sdx, sdz).length()
		if slen > 0.05:
			var mcx := gr.x + mlv.origin.x
			var mcz := gr.y + mlv.origin.z
			var mt := clampf(((mcx - gr.stair_a.x) * sdx + (mcz - gr.stair_a.y) * sdz) / (slen * slen), 0.0, 1.0)
			var to_b := mt >= 0.5
			# необратный марш: A на from_lv, B на to_lv; обратный — наоборот
			var end_lv := (gr.stair_fl if to_b else gr.stair_tl) if gr.stair_rev else (gr.stair_tl if to_b else gr.stair_fl)
			var end_world: Vector2 = gr.stair_b if to_b else gr.stair_a
			var end_y := gr.stair_y1 if to_b else gr.stair_y0
			var elv: LevelData = game.world.levels[end_lv]
			gr.level = end_lv
			gr.x = end_world.x - elv.origin.x
			gr.y = end_world.y - elv.origin.z
			gr.stair = {}
			gr.stair_stage = 0
			gr.stair_world_y = end_y
			gr.state = GrannyAI.PATROL
			gr.decision_t = 0.3
	state["granny"] = {
		"level": gr.level, "x": gr.x, "y": gr.y, "angle": gr.angle,
		"trap_t": gr.trap_t, "wish": gr.stair_wish,
	}
	state["cat"] = {"fed": game.cat.fed, "angry": game.cat.angry, "x": game.cat.x, "y": game.cat.y}

	# содержимое контейнеров: предмет и флаг обыска
	var containers := []
	for lv in game.world.levels:
		for c in lv.containers:
			if c.searched or c.item_id != Items.NONE:
				containers.append({"lv": lv.id, "x": c.x, "y": c.y, "item": int(c.item_id), "s": c.searched})
	state["containers"] = containers

	# предметы на полу
	var grounds := []
	for gi in game.ground_items:
		grounds.append({"id": int(gi["id"]), "lv": int(gi["level"]), "x": float(gi["x"]), "y": float(gi["y"]), "fx": bool(gi.get("fx", false))})
	state["ground_items"] = grounds

	var doors := []
	for lv in game.world.levels:
		for d in lv.doors:
			if d.open and not d.front:
				doors.append({"lv": lv.id, "x": d.x, "y": d.y})
	state["open_doors"] = doors

	var traps := []
	for lv in game.world.levels:
		for t in lv.traps:
			if t.armed:
				traps.append({"lv": lv.id, "x": t.x, "y": t.y})
	state["armed_traps"] = traps

	var meta := {
		"diff_name": game.diff.name,
		"diff_index": game.diff_index,
		"day": game.day,
		"max_days": game.max_days,
		"locks": game.count_locks(),
		"play_time": game.play_time,
		"saved_unix": int(Time.get_unix_time_from_system()),
		"saved_at": Time.get_datetime_string_from_system(false, true),
	}
	var data := {"meta": meta, "state": state}

	# атомарная запись: сначала во временный файл, затем переименование;
	# если платформа не поддерживает rename поверх существующего —
	# откат к прямой записи (файл уже проверенно сериализуем)
	var tmp_rel := _slot_path(slot).trim_prefix("user://") + ".tmp"
	var f := FileAccess.open(_slot_path(slot) + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	if dir != null and dir.rename(tmp_rel, _slot_path(slot).trim_prefix("user://")) == OK:
		return true
	var f2 := FileAccess.open(_slot_path(slot), FileAccess.WRITE)
	if f2 == null:
		return false
	f2.store_string(JSON.stringify(data, "\t"))
	f2.close()
	if dir != null and dir.file_exists(tmp_rel):
		dir.remove(tmp_rel)
	return true

static func load_run(game: GrannyGame, slot: String) -> bool:
	var f := FileAccess.open(_slot_path(slot), FileAccess.READ)
	if f == null:
		return false
	var data = _parse_json(f.get_as_text())
	f.close()
	if typeof(data) != TYPE_DICTIONARY or typeof(data.get("state")) != TYPE_DICTIONARY:
		return false
	var st: Dictionary = data["state"]
	# Сейвы старого формата (v1, до переработки) мигрируют безопасно:
	# геометрия дома и разметка контейнеров изменились, поэтому предметы
	# в контейнерах раздаются заново, инвентарь и предметы на полу
	# не переносятся. Прогресс (день, замки, машина, статистика) сохраняется.
	var old_format := int(st.get("version", 1)) < 2

	game.diff_index = _iv(st.get("diff_index", 1), 1, 0, game.diffs.size() - 1)
	game.diff = game.diffs[game.diff_index]
	game.max_days = _iv(st.get("max_days", game.diff.days), game.diff.days, 1, 99)
	game.day = _iv(st.get("day", 1), 1, 1, game.max_days)
	game.play_time = _fv(st.get("play_time", 0.0), 0.0, 0.0, 1000000.0)
	game.deaths = _iv(st.get("deaths", 0), 0, 0, 999999)
	game.lock4 = _bv(st.get("lock4", false), false)
	game.car_key_installed = _bv(st.get("car_key_installed", false), false)
	game.car_battery_installed = _bv(st.get("car_battery_installed", false), false)
	game.photo_taken = _bv(st.get("photo_taken", false), false)
	var locks_arr: Array = _arr(st.get("locks", [false, false, false]))
	while locks_arr.size() < 3:
		locks_arr.append(false)
	for i in 3:
		game.locks[i] = _bv(locks_arr[i], false)

	game.held_item = Items.NONE
	game.dart_ammo = 0
	game.player.set_held(0)
	if not old_format:
		var held := _iv(st.get("held_item", 0), 0, 0, 99)
		if held != Items.NONE and Items.display_name(held) != "":
			game.held_item = held
			game.player.set_held(held)
			game.held_fx_used = _bv(st.get("held_fx", false), false)
		game.dart_ammo = _iv(st.get("dart_ammo", 0), 0, 0, 3)
	game.clear_ground_items()
	if not old_format:
		for gv in _arr(st.get("ground_items", [])):
			var gvd := _d(gv)
			if gvd.is_empty():
				continue
			var gid := _iv(gvd.get("id", 0), 0, 0, 99)
			var glv := _iv(gvd.get("lv", 0), 0, 0, game.world.levels.size() - 1)
			if gid == Items.NONE or Items.display_name(gid) == "":
				continue
			var gl: LevelData = game.world.levels[glv]
			var gx2 := _fv(gvd.get("x", 1.5), 1.5, 0.5, gl.w - 0.5)
			var gy2 := _fv(gvd.get("y", 1.5), 1.5, 0.5, gl.h - 0.5)
			# не воскрешаем предметы внутри стен и в шахтах лестниц
			if not gl.solid_at(gx2, gy2) and gl.get_tile(int(floor(gx2)), int(floor(gy2))) != LevelData.HOLE:
				game.spawn_ground_item(gid, glv, gx2, gy2, _bv(gvd.get("fx", false), false))
	game.noises.clear()
	game.subs.clear()
	for t in game.throwns:
		if is_instance_valid(t):
			t.queue_free()
	game.throwns.clear()
	for b in game.bloods:
		if is_instance_valid(b):
			b.queue_free()
	game.bloods.clear()
	game.journal = false
	game.target_kind = 0
	game.target_obj = null
	game.prompt = ""
	game.interact_prog = 0.0
	game.interact_label = ""
	game.pickup_t = 0.0
	game.pickup_item = 0
	game.toast_t = 0.0
	game.detect_fx = 0.0
	game.hit_flash = 0.0
	game.shake = 0.0
	game.fade_t = 1.0
	game.attic_alert_t = 0.0
	game.lightning_t = game.time + 30.0 + game.rng.randf() * 30.0

	# Контейнеры. v1: старый дом несовместим — предметы расставляем заново по плану.
	# v2: восстанавливаем и содержимое, и флаги обыска.
	for lv in game.world.levels:
		for c in lv.containers:
			c.searched = false
	if old_format:
		HousePlan.reset_items(game.world.levels)
	else:
		# сначала очистить всё, потом нанести сохранённое
		HousePlan.reset_items(game.world.levels)
		for cd in _arr(st.get("containers", [])):
			var cdd := _d(cd)
			if cdd.is_empty():
				continue
			var clv := _iv(cdd.get("lv", 0), 0, 0, game.world.levels.size() - 1)
			var cl: LevelData = game.world.levels[clv]
			var cc = cl.container_at(_iv(cdd.get("x", -1), -1, -1, 9999), _iv(cdd.get("y", -1), -1, -1, 9999))
			if cc == null:
				continue
			var citem := _iv(cdd.get("item", 0), 0, 0, 99)
			cc.item_id = citem if (citem == Items.NONE or Items.display_name(citem) != "") else Items.NONE
			cc.searched = bool(cd.get("s", false))

	# Двери
	for lv in game.world.levels:
		for d in lv.doors:
			d.open = false
			d.open_t = 0.0
	for od in _arr(st.get("open_doors", [])):
		var odd2 := _d(od)
		if odd2.is_empty():
			continue
		var olvi := _iv(odd2.get("lv", 0), 0, 0, game.world.levels.size() - 1)
		var lv: LevelData = game.world.levels[olvi]
		var d = lv.door_at(_iv(odd2.get("x", -1), -1, -1, 9999), _iv(odd2.get("y", -1), -1, -1, 9999))
		if d != null:
			d.open = true
	game.world.set_garage_open(bool(st.get("garage_open", false)))
	game.world.set_front_locks(game.count_locks())
	game.world.update_doors(1.0)

	# Капканы: только вооружённые из сейва, с проверкой координат и тайла
	game.world.clear_traps()
	for tp in _arr(st.get("armed_traps", [])):
		var tpd := _d(tp)
		if tpd.is_empty():
			continue
		var tl: LevelData = game.world.levels[_iv(tpd.get("lv", 0), 0, 0, game.world.levels.size() - 1)]
		var tx := _fv(tpd.get("x", 0.5), 0.5, 0.5, tl.w - 0.5)
		var ty := _fv(tpd.get("y", 0.5), 0.5, 0.5, tl.h - 0.5)
		var tt := tl.get_tile(int(tx), int(ty))
		if tt == LevelData.FLOOR or tt == LevelData.RUG:
			game.world.add_trap(tl, tx, ty)

	# Игрок
	var ps := _d(st.get("player", {}))
	var p_level := _iv(ps.get("level", 0), 0, 0, game.world.levels.size() - 1)
	var plv: LevelData = game.world.levels[p_level]
	var was_hidden := _bv(ps.get("hidden", false), false)
	var px := _fv(ps.get("x", 5.5), 5.5, 0.5, plv.w - 0.5)
	var py := _fv(ps.get("y", 10.5), 10.5, 0.5, plv.h - 0.5)
	# высота НАД полом уровня: 0..2.8 (марш чердака 2.6). Восстанавливается
	# ТОЛЬКО если точка лежит на тайле шахты лестницы — иначе сейв с пола.
	var ph := _fv(ps.get("h", 0.0), 0.0, 0.0, 2.8)
	game.player.reset_state()
	game.player.dead = false
	game.player.place_at(p_level, px, py, _fv(ps.get("angle", 0.0), 0.0, -PI, PI))
	# из повреждённого сейва точка может попасть в стену — вернём на спавн уровня
	if not was_hidden and plv.solid_at(px, py):
		game.player.place_at(p_level, plv.spawn_x, plv.spawn_y, plv.spawn_a)
	elif ph > 0.3 and plv.stair_tiles.has(Vector2i(int(floor(px)), int(floor(py)))):
		# сохранение в точке лестницы: ставим на сохранённую высоту марша —
		# физика доведёт до рампы, телепорта между этажами нет
		game.player.global_position.y = plv.origin.y + ph
		game.player.velocity = Vector3.ZERO
	game.player.pitch = _fv(ps.get("pitch", 0.0), 0.0, -1.35, 1.35)
	game.player.health = _fv(ps.get("health", 1.0), 1.0, 0.05, 1.0)
	game.player.stamina = _fv(ps.get("stamina", 1.0), 1.0, 0.0, 1.0)
	game.player.battery = _fv(ps.get("battery", 1.0), 1.0, 0.0, 1.0)
	game.player.flashlight_on = _bv(ps.get("flashlight_on", true), true)
	game.player.crouch = _bv(ps.get("crouch", false), false)
	game.player.hidden = false
	game.player.hide_spot = null
	if was_hidden:
		var hs = plv.hide_at(_iv(ps.get("hide_x", -1), -1, -1, 9999), _iv(ps.get("hide_y", -1), -1, -1, 9999))
		if hs != null:
			game.player.enter_hide(hs)
	game.player.apply_camera()

	# Гренни
	var gs := _d(st.get("granny", {}))
	var g_level := _iv(gs.get("level", 0), 0, 0, game.world.levels.size() - 1)
	var glv: LevelData = game.world.levels[g_level]
	var gx := _fv(gs.get("x", 24.5), 24.5, 0.5, glv.w - 0.5)
	var gy := _fv(gs.get("y", 27.5), 27.5, 0.5, glv.h - 0.5)
	game.granny.spawn(glv, gx, gy, _fv(gs.get("angle", 0.0), 0.0, -PI, PI))
	game.granny.trap_t = maxf(2.0, _fv(gs.get("trap_t", 12.0), 12.0, 2.0, 60.0))
	# незавершённый переход между этажами: Гренни сама продолжит путь
	game.granny.stair_wish = _iv(gs.get("wish", -1), -1, -1, game.world.levels.size() - 1)
	game.granny.state = GrannyAI.PATROL
	game.granny.line = ""
	game.granny.line_t = 0.0
	game.granny.update_transform()

	# Кошка
	var cs := _d(st.get("cat", {}))
	game.cat.x = _fv(cs.get("x", 9.5), 9.5, -50.0, 50.0)
	game.cat.y = _fv(cs.get("y", 5.3), 5.3, -50.0, 50.0)
	game.cat.fed = _bv(cs.get("fed", false), false)
	game.cat.angry = _bv(cs.get("angry", false), false)
	game.cat.angry_t = 6.0 if game.cat.angry else 0.0
	game.cat.update_transform()

	game._set_state(GrannyGame.STATE_PLAY)
	return true

static func _parse_json(text: String):
	var parsed = JSON.parse_string(text)
	return parsed
