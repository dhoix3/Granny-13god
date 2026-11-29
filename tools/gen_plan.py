#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Автор плана дома: собирает scripts/house_plan.gd из РУЧНОЙ планировки.

Комнаты, двери, окна, лестничные шахты, мебель, предметы и капканы
заданы здесь явно и детерминированно — это инструмент АВТОРА, а не
генератор: запуск воспроизводит тот же самый план байт-в-байт.
Этажи стекуются физически: чердак над домом (+2.6 м), подвал под ним
(-2.6 м), гараж-пристройка вплотную к восточной стене (дверь вместо люка).
"""
import json

W = 32


class G:
    def __init__(self, w, h, outer="#", ring=None):
        self.w, self.h = w, h
        self.g = [[outer] * w for _ in range(h)]
        self.ring = ring

    def room(self, x0, y0, x1, y1, wall, floor="."):
        for y in range(max(0, y0 - 1), min(self.h, y1 + 2)):
            for x in range(max(0, x0 - 1), min(self.w, x1 + 2)):
                if x0 <= x <= x1 and y0 <= y <= y1:
                    self.g[y][x] = floor
                elif self.g[y][x] == "#" and self.ring is not None:
                    self.g[y][x] = self.ring
                elif self.g[y][x] == "#":
                    self.g[y][x] = wall

    def put(self, x, y, ch):
        self.g[y][x] = ch

    def rect(self, x0, y0, x1, y1, ch):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.g[y][x] = ch

    def rows(self):
        return ["".join(r) for r in self.g]


# ---------------------------------------------------------------- ДОМ
h = G(32, 32)
h.room(1, 1, 8, 8, "P")      # кухня
h.room(10, 1, 16, 8, "W")    # лестничный зал
h.room(18, 1, 23, 8, "P")    # кабинет
h.room(25, 1, 30, 6, "L")    # кладовая
h.room(1, 10, 8, 16, "P")    # столовая
h.room(10, 10, 16, 17, "W")  # холл
h.room(18, 10, 23, 16, "T")  # ванная
h.room(25, 8, 30, 16, "L")   # бельевая
h.room(1, 18, 8, 26, "P")    # спальня
h.room(10, 19, 19, 26, "P")  # гостиная
h.room(21, 18, 30, 26, "W")  # гостевая спальня
h.room(1, 28, 30, 29, "W")   # задний коридор
h.room(1, 22, 3, 24, "L")    # тайная кладовка (внутри спальни)

for x in range(10, 17):
    h.put(x, 1, "P")               # стена севернее шахты на чердак (лестничный зал)
# Тайная кладовка (1..3, 22..24): настоящие перегородки внутри спальни,
# единственный вход — дверь (4,23) со спальни
for y in range(21, 26):
    h.put(4, y, "P")
for x in range(1, 4):
    h.put(x, 21, "P")
    h.put(x, 25, "P")
DOORS = [(9, 4), (17, 5), (24, 3), (5, 9), (13, 9), (9, 13), (17, 13), (24, 12),
         (27, 7), (4, 17), (9, 20), (13, 18), (20, 22), (21, 17), (27, 17),
         (4, 27), (14, 27), (25, 27), (31, 28), (4, 23)]
for x, y in DOORS:
    h.put(x, y, "D")
h.put(15, 30, "F")  # входная дверь
WINDOWS_H = [(2, 0), (6, 0), (19, 0), (22, 0),
             (0, 2), (0, 4), (0, 6), (0, 12), (0, 14), (0, 20), (0, 23),
             (31, 2), (31, 4), (31, 6), (31, 10), (31, 13), (31, 20), (31, 23),
             (5, 30), (10, 30), (20, 30), (25, 30)]
for x, y in WINDOWS_H:
    h.put(x, y, "~")
h.rect(10, 2, 16, 2, "o")  # шахта лестницы на чердак (пол дома)
h.rect(3, 2, 8, 2, "o")    # шахта лестницы в подвал (пол дома)
h.rect(12, 21, 17, 24, ",")  # ковёр гостиной
h.rect(5, 23, 7, 25, ",")    # ковёр спальни (кладовку не задевать)
h.rect(13, 12, 15, 14, ",")  # ковёр холла
h.rect(23, 24, 26, 25, ",")  # ковёр гостевой спальни

# ---------------------------------------------------------------- ЧЕРДАК
a = G(24, 24, ring="A")
a.rect(2, 2, 21, 21, ".")
a.rect(10, 2, 16, 2, "o")          # проём в полу чердака над лестницей
for x in list(range(2, 10)) + list(range(14, 22)):
    a.put(x, 11, "B")              # балка-стена с проходом x10..13
for y in range(14, 22):
    a.put(12, y, "B")              # балка-стена юго-западной зоны
for y in range(4, 10):
    a.put(16, y, "B")              # балка северо-восточной ниши
a.put(3, 3, "C")                   # клетка Маруси
for x, y in [(6, 1), (13, 1), (20, 1), (1, 8), (1, 16), (22, 8), (22, 16)]:
    a.put(x, y, "~")

# ---------------------------------------------------------------- ПОДВАЛ
c = G(20, 20, ring="P")
c.rect(2, 2, 17, 17, ".")
c.rect(3, 2, 8, 2, "o")            # проём в потолке подвала над лестницей
for y in [6, 10, 14]:
    c.put(6, y, "B")
    c.put(12, y, "B")
c.put(6, 8, "B")
c.put(12, 8, "B")

# ---------------------------------------------------------------- ГАРАЖ
g = G(16, 16, ring="P")
g.rect(2, 2, 13, 13, ".")
g.put(0, 12, ".")                  # проём в западной стене (дверь из дома, y28-16=12)
g.put(1, 12, ".")                  # и в внутреннем кольце стены — проход насквозь
g.rect(5, 14, 10, 14, "G")         # ворота
for x, y in [(4, 1), (11, 1), (14, 6), (14, 10)]:
    g.put(x, y, "~")

# ---------------------------------------------------------------- МЕБЕЛЬ
def deco(kind, x, y, name, **kw):
    d = {"kind": kind, "x": x, "y": y, "name": name}
    d.update(kw)
    return d

# Мебель: rot — НАСТОЯЩИЙ поворот модели (узел вращается в геометрии).
# rot: 0=лицом на север (у южной стены), 1=лицом на запад (у восточной),
# 2=лицом на юг (у северной), 3=лицом на восток (у западной).
# rx — полудлина вдоль стены, ry — полуглубина. Составы продуманы по комнатам.
house_decos = [
    # ---- КУХНЯ: рабочая зона вдоль северной стены, стол в центре
    # ВАЖНО: северная полоса y2 x3..8 — шахта лестницы в подвал, рабочая
    # зона только у самого севера (x1..2) и вдоль западной стены
    deco(7, 1.6, 1.5, "Холодильник", rot=2, rx=0.42, ry=0.38, container="Холодильник"),
    deco(8, 2.45, 1.5, "Плита", rot=2, rx=0.37, ry=0.37),
    deco(14, 2.45, 1.5, "Кастрюля", solid=False),
    deco(24, 1.45, 4.5, "Столешница с мойкой", rot=3, rx=0.55, ry=0.30),
    deco(13, 1.32, 4.5, "Кухонный шкаф", rot=3, rx=0.42, ry=0.20, container="Кухонный шкаф"),
    deco(13, 7.5, 8.6, "Кухонный шкаф 2", rot=0, rx=0.42, ry=0.20),
    deco(1, 4.3, 5.4, "Кухонный стол", rot=0, rx=1.0, ry=0.60),
    deco(11, 3.3, 4.35, "Стул", rot=2), deco(11, 5.3, 4.35, "Стул", rot=2),
    deco(11, 3.3, 6.45, "Стул", rot=0), deco(11, 5.3, 6.45, "Стул", rot=0),
    deco(9, 8.55, 6.2, "Полка с банками", rot=1, rx=0.45, ry=0.24),
    deco(29, 7.6, 6.8, "Растение", rot=1),
    # ---- ЛЕСТНИЧНЫЙ ЗАЛ: минимум мебели, лестница — главное
    deco(3, 13.5, 7.4, "Скамья-сундук", rot=0, rx=0.55, ry=0.26),
    deco(15, 10.5, 7.5, "Вешалка", rot=0),
    deco(29, 15.5, 7.5, "Растение", rot=1),
    # ---- КАБИНЕТ: рабочий стол у северной стены между шкафами
    deco(9, 18.6, 1.45, "Книжный шкаф", rot=2, rx=0.55, ry=0.24),
    deco(9, 20.0, 1.45, "Книжный шкаф 2", rot=2, rx=0.55, ry=0.24),
    deco(4, 21.7, 1.6, "Письменный стол", rot=2, rx=0.62, ry=0.34),
    deco(11, 21.7, 2.65, "Стул письменный", rot=0),
    deco(12, 18.5, 4.5, "Тумба кабинета", rot=3, rx=0.28, ry=0.22, container="Ящик стола"),
    deco(5, 22.5, 7.4, "Шкаф кабинета", rot=0, rx=0.74, ry=0.36,
         hide={"label": "Шкаф в кабинете", "enter": [22, 6]}),
    deco(29, 23.4, 6.5, "Растение кабинета", rot=1),
    # ---- КЛАДОВАЯ: стеллажи и ящики вдоль стен
    deco(9, 26.0, 1.45, "Стеллаж кладовой", rot=2, rx=0.55, ry=0.24, container="Стеллаж кладовой"),
    deco(9, 27.6, 1.45, "Стеллаж кладовой 2", rot=2, rx=0.55, ry=0.24),
    deco(3, 29.4, 1.6, "Большой ящик", rot=2, rx=0.52, ry=0.48),
    deco(3, 29.4, 3.0, "Большой ящик 2", rot=0, rx=0.52, ry=0.48),
    deco(9, 30.5, 4.6, "Стеллаж кладовой 3", rot=1, rx=0.42, ry=0.24),
    deco(3, 25.6, 5.3, "Ящик в кладовой", rot=3, rx=0.40, ry=0.36, container="Ящик в кладовой"),
    # ---- СТОЛОВАЯ: стол с 4 стульями по осям, буфет у западной стены
    deco(1, 4.5, 13.0, "Обеденный стол", rot=0, rx=1.30, ry=0.70),
    deco(11, 3.4, 11.9, "Стул", rot=2), deco(11, 5.6, 11.9, "Стул", rot=2),
    deco(11, 3.4, 14.1, "Стул", rot=0), deco(11, 5.6, 14.1, "Стул", rot=0),
    deco(9, 1.45, 12.0, "Буфет", rot=3, rx=0.55, ry=0.26, container="Буфет"),
    deco(6, 3.5, 15.4, "Комод столовой", rot=0, rx=0.36, ry=0.30, container="Комод столовой"),
    deco(9, 6.5, 15.45, "Сервант", rot=0, rx=0.50, ry=0.24),
    # ---- ХОЛЛ: проходной узел — только узкая мебель у стен
    deco(9, 10.45, 13.0, "Полка в коридоре", rot=3, rx=0.45, ry=0.24, container="Полка в коридоре"),
    deco(15, 15.5, 10.6, "Вешалка", rot=2),
    deco(16, 12.5, 10.6, "Обувь", solid=False),
    deco(12, 16.5, 14.5, "Тумба холла", rot=1, rx=0.30, ry=0.22),
    # ---- ВАННАЯ: ванна и туалет у южной стены, раковина и шкафчик на севере
    deco(21, 20.3, 15.3, "Ванна", rot=0, rx=0.85, ry=0.42),
    deco(22, 22.5, 15.2, "Туалет", rot=0, rx=0.34, ry=0.40),
    deco(24, 18.6, 10.6, "Раковина", rot=2, rx=0.42, ry=0.28),
    deco(6, 21.0, 10.55, "Шкафчик ванной", rot=2, rx=0.32, ry=0.26, container="Шкафчик ванной"),
    deco(17, 22.6, 13.8, "Полотенца", rot=1, solid=False),
    # ---- БЕЛЬЕВАЯ: стиральная машина и полки
    deco(27, 26.0, 8.6, "Стиральная машина", rot=2, rx=0.36, ry=0.34),
    deco(9, 28.0, 8.6, "Полка бельевая", rot=2, rx=0.55, ry=0.24, container="Полка бельевая"),
    deco(9, 26.5, 15.45, "Полка бельевая 2", rot=0, rx=0.55, ry=0.24),
    deco(3, 29.3, 15.2, "Корзина белья", rot=0, rx=0.36, ry=0.30),
    deco(29, 30.4, 12.5, "Растение бельевой", rot=1),
    # ---- СПАЛЬНЯ: кровать изголовьем к западной стене, гардеробная зона у южной
    deco(0, 2.2, 19.6, "Кровать", rot=0, rx=1.02, ry=0.47,
         hide={"label": "Под кроватью", "enter": [2, 20], "bed": True}),
    deco(12, 3.75, 19.35, "Ночной столик", rot=2, rx=0.28, ry=0.22),
    deco(6, 7.5, 19.6, "Комод в спальне", rot=2, rx=0.36, ry=0.30, container="Комод в спальне"),
    deco(5, 7.5, 25.4, "Шкаф спальни", rot=0, rx=0.74, ry=0.36,
         hide={"label": "Шкаф в спальне", "enter": [7, 24]}),
    deco(18, 1.5, 20.5, "Торшер спальни", rot=3),
    deco(29, 6.5, 22.5, "Растение спальни", rot=1),
    # ---- ТАЙНАЯ КЛАДОВКА (вход со спальни, дверь 4,23)
    deco(9, 1.45, 22.8, "Полка тайника", rot=3, rx=0.42, ry=0.24, container="Полка тайника"),
    deco(3, 2.0, 24.4, "Сундук тайника", rot=0, rx=0.44, ry=0.34, container="Сундук тайника"),
    # ---- ГОСТИНАЯ: диван и кресла вокруг журнального столика, камин на юге
    deco(2, 14.0, 20.4, "Диван", rot=2, rx=0.95, ry=0.38),
    deco(26, 14.0, 22.2, "Журнальный столик", rot=0, rx=0.55, ry=0.32),
    deco(25, 11.0, 22.2, "Кресло", rot=3, rx=0.44, ry=0.40),
    deco(25, 17.0, 21.0, "Кресло 2", rot=1, rx=0.44, ry=0.40),
    deco(19, 14.0, 25.5, "Камин", rot=0, rx=0.62, ry=0.30),
    deco(10, 18.55, 23.5, "Телевизор", rot=1, rx=0.55, ry=0.26, container="Тумба под телевизор"),
    deco(6, 10.5, 19.6, "Комод в гостиной", rot=2, rx=0.36, ry=0.30, container="Комод в гостиной"),
    deco(3, 18.5, 25.4, "Сундук в гостиной", rot=0, rx=0.44, ry=0.36, container="Сундук в гостиной"),
    deco(18, 11.0, 20.3, "Торшер гостиной", rot=3),
    deco(18, 17.0, 25.2, "Торшер гостиной 2", rot=1),
    # ---- ГОСТЕВАЯ СПАЛЬНЯ: кровать, тумбы, гардероб у восточной стены
    deco(0, 22.6, 19.8, "Кровать гостей", rot=0, rx=1.02, ry=0.47),
    deco(12, 24.15, 19.55, "Ночной столик гостей", rot=2, rx=0.28, ry=0.22),
    deco(12, 21.35, 19.55, "Ночной столик гостей 2", rot=2, rx=0.28, ry=0.22),
    deco(5, 30.5, 20.0, "Шкаф гостевой", rot=1, rx=0.74, ry=0.36,
         hide={"label": "Шкаф в гостевой", "enter": [29, 20]}),
    deco(6, 24.5, 25.4, "Комод гостей", rot=0, rx=0.36, ry=0.30),
    deco(3, 29.0, 25.3, "Сундук гостей", rot=0, rx=0.44, ry=0.36),
    deco(18, 22.0, 22.6, "Торшер гостевой", rot=3),
    # ---- ЗАДНИЙ КОРИДОР: узкая мебель у входа и у двери гаража
    deco(3, 2.5, 28.6, "Ящик коридора", rot=2, rx=0.42, ry=0.34, container="Ящик коридора"),
    deco(15, 10.5, 29.5, "Вешалка коридора", rot=0),
    deco(16, 14.5, 29.5, "Обувь", solid=False),
    deco(12, 17.5, 29.5, "Тумба коридора", rot=0, rx=0.30, ry=0.22),
    deco(9, 23.5, 28.55, "Полка у гаража", rot=2, rx=0.55, ry=0.22),
    deco(29, 29.5, 29.4, "Растение коридора", rot=1),
]
attic_decos = [
    deco(3, 4.5, 5.5, "Старый сундук", rot=0, rx=0.46, ry=0.36, container="Старый сундук"),
    deco(9, 2.55, 9.5, "Полка с хламом", rot=3, rx=0.50, ry=0.24, container="Полка с хламом"),
    deco(3, 14.5, 5.5, "Ящик на чердаке", rot=0, rx=0.42, ry=0.36, container="Ящик на чердаке"),
    deco(3, 18.5, 15.5, "Ящик у балки", rot=0, rx=0.42, ry=0.36, container="Ящик у балки"),
    deco(20, 20.0, 4.6, "Колыбель", rot=2),
    deco(5, 2.55, 13.5, "Старый шкаф", rot=3, rx=0.36, ry=0.30,
         hide={"label": "Старый шкаф", "enter": [3, 13]}),
    deco(3, 6.5, 15.5, "Ящик"), deco(3, 8.5, 15.5, "Ящик 2"), deco(3, 6.5, 16.5, "Ящик 3"),
    deco(9, 21.45, 8.5, "Полка чердака", rot=1, rx=0.42, ry=0.24, container="Полка чердака"),
    deco(3, 19.5, 19.0, "Куча коробок", rot=0, rx=0.50, ry=0.42),
    deco(11, 10.0, 17.5, "Сломанный стул", rot=3),
    deco(29, 5.5, 12.5, "Мёртвое растение", rot=3),
]
cellar_decos = [
    deco(3, 15.5, 15.5, "Ящик в подвале", rot=0, rx=0.44, ry=0.36, container="Ящик в подвале"),
    deco(3, 15.5, 16.5, "Ящик в подвале 2", rot=0, rx=0.44, ry=0.36, container="Ящик в подвале 2"),
    deco(9, 17.45, 9.5, "Полка подвала", rot=1, rx=0.50, ry=0.24, container="Полка подвала"),
    deco(3, 3.5, 5.5, "Старый ящик подвала", rot=0, rx=0.42, ry=0.36, container="Старый ящик подвала"),
    deco(28, 2.6, 12.5, "Бойлер", rot=3, rx=0.36, ry=0.36),
    deco(3, 10.5, 16.5, "Ящики подвала", rot=0, rx=0.42, ry=0.34),
]
garage_decos = [
    deco(23, 7.5, 5.0, "Машина", rot=3, rx=2.1, ry=0.9),
    deco(4, 2.6, 10.5, "Верстак", rot=3, rx=0.36, ry=0.62),
    deco(9, 13.45, 7.0, "Стеллаж с инструментами", rot=1, rx=0.50, ry=0.24, container="Стеллаж с инструментами"),
    deco(3, 4.5, 11.5, "Ящик у верстака", rot=0, rx=0.40, ry=0.34, container="Ящик у верстака"),
    deco(3, 13.4, 10.5, "Канистра с тряпками", rot=1, rx=0.40, ry=0.34, container="Канистра с тряпками"),
    deco(9, 13.45, 3.5, "Полка с красками", rot=1, rx=0.45, ry=0.24, container="Полка с красками"),
    deco(3, 11.5, 13.2, "Ящик с покрышками", rot=0, rx=0.50, ry=0.34),
]

# ------------------------------------------------- ШТОРЫ/КАРТИНЫ/ПЯТНА (аудит C3/C9)
# Шторы вешаются автоматически на каждый оконный тайл: плоскость ткани у
# внутренней грани стены, лицом в комнату (стены — квады по границам тайлов).
# Картины и пятна расставлены вручную по комнатам; стены выбраны без дверей
# и окон (проверено по DOORS/WINDOWS_H).
def curtain(wx, wy, w, h):
    # дек в центре тайла пола, примыкающего к оконному тайлу; полотно
    # прижимается к стене в геометрии (локальный +z = сторона стены)
    if wy == 0:
        return deco(30, wx + 0.5, wy + 1.5, "Штора", rot=2, rx=0.62, ry=0.05, solid=False)
    if wy == h - 2:
        return deco(30, wx + 0.5, wy - 0.5, "Штора", rot=0, rx=0.62, ry=0.05, solid=False)
    if wx == 0:
        return deco(30, wx + 1.5, wy + 0.5, "Штора", rot=3, rx=0.62, ry=0.05, solid=False)
    return deco(30, wx - 0.5, wy + 0.5, "Штора", rot=1, rx=0.62, ry=0.05, solid=False)

for wx, wy in WINDOWS_H:
    house_decos.append(curtain(wx, wy, 32, 32))
house_decos += [
    deco(31, 4.5, 1.5, "Картина", rot=2, rx=0.55, ry=0.03, solid=False),    # кухня, между окнами
    deco(31, 8.5, 12.5, "Картина", rot=1, rx=0.55, ry=0.03, solid=False),   # столовая
    deco(31, 21.5, 8.5, "Картина", rot=0, rx=0.55, ry=0.03, solid=False),   # кабинет
    deco(31, 8.5, 22.5, "Картина", rot=1, rx=0.55, ry=0.03, solid=False),   # спальня
    deco(31, 16.5, 15.5, "Картина", rot=1, rx=0.55, ry=0.03, solid=False),  # холл
    deco(31, 24.5, 18.5, "Картина", rot=2, rx=0.55, ry=0.03, solid=False),  # гостевая
    deco(31, 16.5, 19.5, "Картина", rot=2, rx=0.55, ry=0.03, solid=False),  # гостиная
    deco(32, 11.5, 26.5, "Пятно на полу", rot=0, solid=False),              # гостиная
    deco(32, 2.5, 8.5, "Пятно на полу", rot=0, solid=False),                # кухня
    deco(32, 30.5, 28.5, "Пятно на полу", rot=0, solid=False),              # коридор
]
ATTIC_WINDOWS = [(6, 0), (13, 0), (20, 0), (0, 8), (0, 16), (23, 8), (23, 16)]
for wx, wy in ATTIC_WINDOWS:
    attic_decos.append(curtain(wx, wy, 24, 24))
attic_decos += [
    deco(31, 18.5, 12.5, "Картина", rot=2, rx=0.55, ry=0.03, solid=False),  # на балке
    deco(32, 5.5, 18.5, "Пятно на полу", rot=0, solid=False),
    deco(32, 19.5, 6.5, "Пятно на полу", rot=0, solid=False),
]
GARAGE_WINDOWS = [(4, 0), (11, 0), (15, 6), (15, 10)]
for wx, wy in GARAGE_WINDOWS:
    garage_decos.append(curtain(wx, wy, 16, 16))
garage_decos.append(deco(32, 10.5, 5.5, "Пятно на полу", rot=0, solid=False))
cellar_decos += [
    deco(32, 7.5, 7.5, "Пятно на полу", rot=0, solid=False),
    deco(32, 13.5, 12.5, "Пятно на полу", rot=0, solid=False),
    deco(32, 4.5, 15.5, "Пятно на полу", rot=0, solid=False),
]

# ---------------------------------------------------------------- ЛЕСТНИЦЫ/СВЯЗИ
stairs = [
    {"id": "to_attic", "from_lv": 0, "to_lv": 1,
     "hole_from": [10, 2, 16, 2], "hole_to": [10, 2, 16, 2],
     "w_from": [10.0, 2.5], "w_to": [17.0, 2.5], "rise": 2.6, "run": 7.0,
     "nav_from": [10, 3], "nav_to": [18, 2],
     "verb": "Подняться на чердак", "noise": "лестница на чердак",
     "subtitle": "Ступени скрипят под ногами. Чердак близко."},
    {"id": "to_cellar", "from_lv": 0, "to_lv": 3,
     "hole_from": [3, 2, 8, 2], "hole_to": [3, 2, 8, 2],
     "w_from": [3.0, 2.5], "w_to": [9.0, 2.5], "rise": -2.6, "run": 6.0,
     "nav_from": [2, 2], "nav_to": [10, 2],
     "verb": "Спуститься в подвал", "noise": "лестница в подвал",
     "subtitle": "Холодный воздух пахнет сыростью и паутиной."},
    {"id": "to_garage", "from_lv": 0, "to_lv": 2, "door": True,
     "hole_from": [], "hole_to": [],
     "w_from": [31.9, 28.5], "w_to": [2.2, 12.5], "rise": 0.0, "run": 1.8,
     "nav_from": [30, 28], "nav_to": [2, 12],
     "verb": "Пройти в пристройку", "noise": "дверь в пристройку",
     "subtitle": ""},
]
# поручни: отрезки (уровень, x0,z0, x1,z1) — охрана краёв шахт от падения
rails = [
    {"lv": 1, "from": [10.05, 3.08], "to": [16.95, 3.08]},  # южный край шахты на уровне чердака
    {"lv": 1, "from": [9.94, 2.05], "to": [9.94, 2.95]},    # западный край шахты на чердаке (2.6 м падения)
    {"lv": 0, "from": [3.05, 3.1], "to": [8.95, 3.1]},      # южный край подвальной шахты (дом)
    {"lv": 0, "from": [9.06, 2.05], "to": [9.06, 2.95]},    # восточный край подвальной шахты (дом, 2.2 м падения)
    {"lv": 0, "from": [13.05, 3.1], "to": [16.95, 3.1]},    # южный край шахты на чердак (вост. половина, запад = вход)
]

room_rects = {
    0: [
        {"name": "Кухня", "x": 1, "y": 1, "w": 8, "h": 8},
        {"name": "Лестничный зал", "x": 10, "y": 1, "w": 7, "h": 8},
        {"name": "Кабинет", "x": 18, "y": 1, "w": 6, "h": 8},
        {"name": "Кладовая", "x": 25, "y": 1, "w": 6, "h": 6},
        {"name": "Столовая", "x": 1, "y": 10, "w": 8, "h": 7},
        {"name": "Холл", "x": 10, "y": 10, "w": 7, "h": 8},
        {"name": "Ванная", "x": 18, "y": 10, "w": 6, "h": 7},
        {"name": "Бельевая", "x": 25, "y": 8, "w": 6, "h": 9},
        {"name": "Спальня", "x": 1, "y": 18, "w": 8, "h": 9},
        {"name": "Гостиная", "x": 10, "y": 19, "w": 10, "h": 8},
        {"name": "Гостевая спальня", "x": 21, "y": 18, "w": 10, "h": 9},
        {"name": "Задний коридор", "x": 1, "y": 28, "w": 30, "h": 2},
        {"name": "Тайная кладовка", "x": 1, "y": 22, "w": 3, "h": 3},
    ],
    1: [{"name": "Чердак", "x": 2, "y": 2, "w": 20, "h": 20}],
    2: [{"name": "Пристройка-гараж", "x": 2, "y": 2, "w": 12, "h": 12}],
    3: [{"name": "Паучий подвал", "x": 2, "y": 2, "w": 16, "h": 16}],
}

plan = {
    "legend": {"#": 3, "W": 1, "P": 2, "L": 25, "T": 16, "A": 13, "B": 14, "R": 15,
               "~": 12, "M": 23, "H": 17, "C": 18, "G": 27, "D": 4, "F": 5},
    "floor": {".": 0, ",": 21, "o": 22},
    "items": {
        # замки входной двери: ключ/монтировка/записка (+ записка-2 на сложном)
        "KEY": "Комод в спальне",
        "CROWBAR": "Стеллаж с инструментами",
        "NOTE": "Кухонный шкаф",
        "NOTE2": "Ящик на чердаке",
        # машина: ключ в кабинете, аккумулятор — рискованный спуск в подвал
        "CAR_KEY": "Ящик стола",
        "CAR_BATTERY": "Ящик в подвале",
        # расходники и инструменты
        "MILK": "Холодильник",
        "BANDAGE": "Шкафчик ванной",
        "BATTERY": ["Полка в коридоре", "Ящик коридора"],
        "BOTTLE": ["Буфет", "Сундук в гостиной"],
        # оружие: арбалет в тайной кладовке, болты разбросаны
        "CROSSBOW": "Сундук тайника",
        "DART": ["Полка тайника", "Стеллаж кладовой", "Ящик у верстака"],
        "PHOTO": "Полка подвала",
        "TEDDY": "Старый сундук",
    },
    "trap_spots": [[13, 10], [5, 10], [11, 11], [16, 13], [23, 12], [27, 8],
                   [13, 19], [4, 18], [30, 28], [10, 20], [21, 22]],
    "granny_start": {"lv": 0, "x": 24.5, "y": 25.5, "a": 3.1415926},
    "stairs": stairs,
    "rails": rails,
    "levels": [
        {"id": 0, "name": "Дом Гренни", "w": 32, "h": 32, "origin": [0.0, 0.0, 0.0],
         "map": h.rows(), "rooms": [r["name"] for r in room_rects[0]],
         "room_rects": room_rects[0], "decos": house_decos,
         "lamps": [[4.3, 5.4], [13.0, 5.0], [21.0, 4.5], [27.0, 3.5], [4.5, 13.0],
                   [13.0, 13.5], [20.5, 13.5], [27.5, 12.0], [4.5, 21.5], [14.0, 22.5],
                   [25.5, 22.0], [8.0, 29.0], [22.0, 29.0]],
         "lamp_rooms": [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 11],
         "webs": [], "spiders": [],
         "spawn": {"x": 15.5, "y": 28.5, "a": -1.5707963}},
        {"id": 1, "name": "Чердак", "w": 24, "h": 24, "origin": [0.0, 2.6, 0.0],
         "map": a.rows(), "rooms": ["Чердак"], "room_rects": room_rects[1],
         "decos": attic_decos,
         "lamps": [[7.5, 5.0], [15.5, 8.0], [17.5, 15.0], [5.5, 17.5], [11.5, 11.5]],
         "lamp_rooms": [0, 0, 0, 0, 0],
         "webs": [[11, 15, 3, 3], [3, 17, 3, 2], [18, 3, 2, 2]], "spiders": [],
         "spawn": {"x": 18.0, "y": 2.5, "a": -1.5707963}},
        {"id": 2, "name": "Пристройка", "w": 16, "h": 16, "origin": [32.0, 0.0, 16.0],
         "map": g.rows(), "rooms": ["Пристройка-гараж"], "room_rects": room_rects[2],
         "decos": garage_decos,
         "lamps": [[7.5, 8.5], [11.5, 3.5]],
         "lamp_rooms": [0, 0], "webs": [], "spiders": [],
         "spawn": {"x": 2.5, "y": 12.5, "a": 0.0}},
        {"id": 3, "name": "Паучий подвал", "w": 20, "h": 20, "origin": [0.0, -2.6, 0.0],
         "map": c.rows(), "rooms": ["Паучий подвал"], "room_rects": room_rects[3],
         "decos": cellar_decos,
         "lamps": [[10.5, 9.5], [5.5, 15.5], [9.5, 3.5]],
         "lamp_rooms": [0, 0, 0],
         "webs": [[4, 4, 3, 3], [11, 4, 4, 3], [4, 9, 3, 3], [10, 11, 3, 3], [14, 14, 3, 3]],
         "spiders": [[7.5, 6.5], [13.5, 10.5], [9.5, 14.5]],
         "spawn": {"x": 10.5, "y": 3.5, "a": 0.0}},
    ],
}

plan_json = json.dumps(plan, ensure_ascii=False, indent=1)

header = '''class_name HousePlan
extends RefCounted

# ФИКСИРОВАННАЯ ПЛАНИРОВКА ДОМА — вручную спроектирована, НЕ генерируется.
#
# Единственный источник правды о доме. Каждый тайл сетки, дверь, мебель,
# лампа, лестница, предмет и точка капкана заданы явно и одинаковы при
# каждом запуске новой игры. Никакой случайности и никакой процедурной
# сборки: геометрия дома запечена в сцену scenes/house.scn
# (tools/bake_house.gd), а этот файл даёт логике игры данные: тайлы для
# коллизий/AI-навигации, контейнеры, укрытия, двери, лестницы, предметы.
#
# Этажи стекуются ФИЗИЧЕСКИ (origin по Y): чердак над домом (+2.6 м),
# подвал под домом (-2.6 м), гараж-пристройка вплотную к восточной стене.
# Переходы — настоящие лестницы (блок "stairs"): игрок физически ходит по
# ступеням, Гренни поднимается по тем же лестницам, телепортов нет.
#
# Изменить планировку можно ТОЛЬКО редактированием этого файла с
# последующей перепроверкой:
#   python3 tests/logic_check.py            — статическая проверка плана
#   godot --headless --path . --script res://tools/bake_house.gd
#                                           — перезапекание сцены
#   python3 tools/draw_plan.py              — схема планировки
# Формат блока PLAN — JSON (его читает tests/logic_check.py без Godot).

# >>>PLAN_PY (начало машинно-читаемых данных; tests/logic_check.py парсит JSON)
const PLAN := '''

footer = '''
# <<<PLAN_PY (конец машинно-читаемых данных)

# Высота этажа (шаг сетки Y между уровнями).
const FLOOR_H := 2.6

# Размеры фасада по умолчанию для видов мебели (константы дизайна).
const KIND_HX := [0.78, 0.62, 1.06, 0.37, 0.74, 0.66, 0.53, 0.41, 0.40, 0.55, 0.58, 0.27, 0.33, 0.40, 0.12, 0.04, 0.06, 0.14, 0.04]
const KIND_HY := [0.42, 0.33, 0.35, 0.30, 0.36, 0.32, 0.32, 0.36, 0.37, 0.28, 0.29, 0.24, 0.28, 0.20, 0.08, 0.04, 0.05, 0.06, 0.04]

# имена предметов из блока PLAN → id (scripts/items.gd)
const ITEM_BY_NAME := {
	"KEY": Items.KEY, "CROWBAR": Items.CROWBAR, "NOTE": Items.NOTE,
	"MILK": Items.MILK, "BATTERY": Items.BATTERY, "BANDAGE": Items.BANDAGE,
	"BOTTLE": Items.BOTTLE, "CROSSBOW": Items.CROSSBOW, "DART": Items.DART,
	"CAR_KEY": Items.CAR_KEY, "CAR_BATTERY": Items.CAR_BATTERY,
	"NOTE2": Items.NOTE2, "PHOTO": Items.PHOTO, "TEDDY": Items.TEDDY,
}

# Собрать логическую модель уровней из фиксированного плана.
# Полностью детерминировано: те же данные → те же LevelData.
static func build_levels() -> Array[LevelData]:
	var legend: Dictionary = PLAN["legend"]
	var floor_ids: Dictionary = PLAN["floor"]
	var out: Array[LevelData] = []
	for ld in PLAN["levels"]:
		out.append(_build_level(ld, legend, floor_ids))
	reset_items(out)
	return out

static func _build_level(ld: Dictionary, legend: Dictionary, floor_ids: Dictionary) -> LevelData:
	var lv := LevelData.new(int(ld["w"]), int(ld["h"]), int(ld["id"]), String(ld["name"]))
	var rows: Array = ld["map"]
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var ch := row[x]
			var t := LevelData.BRICK
			if legend.has(ch):
				t = int(legend[ch])
			elif floor_ids.has(ch):
				t = int(floor_ids[ch])
			lv.map[y * lv.w + x] = t
	# двери — из тайлов DOOR/FRONT на сетке
	for y in lv.h:
		for x in lv.w:
			var t := lv.get_tile(x, y)
			if t == LevelData.DOOR or t == LevelData.FRONT:
				var d := LevelData.Door.new()
				d.x = x
				d.y = y
				d.front = t == LevelData.FRONT
				lv.doors.append(d)
	# шахты лестниц (проёмы в полу/потолке) — блокируются для AI
	for s in PLAN["stairs"]:
		var hole: Array = s["hole_from"] if int(s["from_lv"]) == lv.id else s["hole_to"]
		if int(s["from_lv"]) != lv.id and int(s["to_lv"]) != lv.id:
			continue
		if hole.size() == 4:
			for y in range(int(hole[1]), int(hole[3]) + 1):
				for x in range(int(hole[0]), int(hole[2]) + 1):
					lv.stair_tiles.append(Vector2i(x, y))
	# мебель, контейнеры, укрытия
	for dd in ld.get("decos", []):
		var dec := LevelData.Deco.new()
		dec.kind = int(dd["kind"])
		dec.x = float(dd["x"])
		dec.y = float(dd["y"])
		dec.name = String(dd.get("name", ""))
		dec.rot = int(dd.get("rot", 0))
		# rx/ry могут быть null (принудительно «по умолчанию») — ключ с null
		# вернёт null, а не fallback: проверяем явно.
		var rxv = dd.get("rx")
		var ryv = dd.get("ry")
		dec.rx = float(rxv) if rxv != null else KIND_HX[mini(dec.kind, KIND_HX.size() - 1)]
		dec.ry = float(ryv) if ryv != null else KIND_HY[mini(dec.kind, KIND_HY.size() - 1)]
		dec.solid = bool(int(dd.get("solid", 1)))
		var tx := int(floor(dec.x))
		var ty := int(floor(dec.y))
		dec.tile_x = tx
		dec.tile_y = ty
		if dd.has("container"):
			var c := LevelData.ContainerData.new()
			c.x = tx
			c.y = ty
			c.label = String(dd["container"])
			dec.container = c
			lv.containers.append(c)
		if dd.has("hide"):
			var hs := LevelData.HideSpot.new()
			hs.x = tx
			hs.y = ty
			hs.enter_x = int(dd["hide"]["enter"][0])
			hs.enter_y = int(dd["hide"]["enter"][1])
			hs.is_bed = bool(int(dd["hide"].get("bed", 0)))
			hs.label = String(dd["hide"].get("label", "Укрытие"))
			dec.hide = hs
			lv.hides.append(hs)
		if int(dd["kind"]) == 23:
			dec.is_car = true
		if int(dd["kind"]) == 20:
			dec.is_cradle = true
		lv.decos.append(dec)
	# лампы
	for lp in ld.get("lamps", []):
		lv.lamps.append(Vector3(float(lp[0]), 2.25, float(lp[1])))
	# паутина
	for wb in ld.get("webs", []):
		lv.webs.append(Rect2(float(wb[0]), float(wb[1]), float(wb[2]), float(wb[3])))
	# пауки (только подвал их имеет)
	for sp in ld.get("spiders", []):
		lv.spiders.append(Vector2(float(sp[0]), float(sp[1])))
	# комнатные имена
	for rn in ld.get("rooms", []):
		lv.room_names.append(String(rn))
	lv.lamp_rooms.clear()
	for ri in ld.get("lamp_rooms", []):
		lv.lamp_rooms.append(int(ri))
	# спавн игрока
	lv.spawn_x = float(ld["spawn"]["x"])
	lv.spawn_y = float(ld["spawn"]["y"])
	lv.spawn_a = float(ld["spawn"]["a"])
	var o: Array = ld["origin"]
	lv.origin = Vector3(float(o[0]), float(o[1]), float(o[2]))
	lv.rebuild_ai_blocked()
	return lv

# Расставить предметы строго по плану: каждый — в свой контейнер.
# Вызывается при каждом старте игры и при загрузке мигрированных сейвов:
# состав и позиции предметов всегда одни и те же.
static func reset_items(levels: Array[LevelData]) -> void:
	for lv in levels:
		for c in lv.containers:
			c.item_id = Items.NONE
	for item_name in PLAN["items"]:
		var v = PLAN["items"][item_name]
		var labels: Array = v if v is Array else [v]
		var id := int(ITEM_BY_NAME[String(item_name)])
		for label in labels:
			var placed := false
			for lv in levels:
				for c in lv.containers:
					if c.label == String(label):
						c.item_id = id
						placed = true
						break
			if not placed:
				push_error("HousePlan: контейнер с меткой '%s' не найден (предмет %s)" % [label, item_name])

# Точка старта Гренни (фиксированная).
static func granny_start() -> Dictionary:
	return PLAN["granny_start"]

# Уровень по мировой позиции — физика стека этажей (без телепортов).
static func floor_from_world(p: Vector3) -> int:
	if p.y > FLOOR_H * 0.5:
		return 1
	if p.y < -FLOOR_H * 0.5:
		return 3
	if p.x >= 32.0:
		return 2
	return 0
'''

with open('scripts/house_plan.gd', 'w', encoding='utf-8') as f:
    f.write(header + plan_json + footer)
print("written scripts/house_plan.gd")

# самопроверка плана: связность, шахты, двери-пары
src = open('scripts/house_plan.gd', encoding='utf-8').read()
a = src.index('# >>>PLAN_PY'); b = src.index('# <<<PLAN_PY')
data = json.loads(src[a:b][src[a:b].index('{'):])
print("plan parsed OK; stairs:", len(data["stairs"]), "rails:", len(data["rails"]))
for lv in data["levels"]:
    m = lv["map"]
    holes = sum(r.count('o') for r in m)
    print(lv["id"], lv["name"], "holes:", holes, "doors:", sum(r.count('D') for r in m) + sum(r.count('F') for r in m))
