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
DOORS = [(9, 4), (17, 5), (24, 3), (5, 9), (13, 9), (9, 13), (17, 13), (24, 12),
         (27, 7), (4, 17), (9, 20), (13, 18), (20, 22), (21, 17), (27, 17),
         (4, 27), (14, 27), (25, 27), (31, 28), (4, 23)]
for x, y in DOORS:
    h.put(x, y, "D")
h.put(15, 30, "F")  # входная дверь
WINDOWS_H = [(2, 0), (6, 0), (12, 0), (15, 0), (19, 0), (22, 0),
             (0, 4), (0, 6), (0, 12), (0, 14), (0, 20), (0, 23),
             (31, 2), (31, 4), (31, 10), (31, 13), (31, 20), (31, 23),
             (5, 30), (10, 30), (20, 30), (25, 30)]
for x, y in WINDOWS_H:
    h.put(x, y, "~")
h.rect(10, 2, 16, 2, "o")  # шахта лестницы на чердак (пол дома)
h.rect(3, 2, 8, 2, "o")    # шахта лестницы в подвал (пол дома)
h.rect(12, 21, 17, 24, ",")  # ковёр гостиной
h.rect(4, 23, 7, 25, ",")    # ковёр спальни
h.rect(13, 12, 15, 14, ",")  # ковёр холла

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
for x, y in [(6, 0), (13, 0), (20, 0), (0, 8), (0, 16), (23, 8), (23, 16)]:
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
for x, y in [(4, 0), (11, 0), (15, 6), (15, 10)]:
    g.put(x, y, "~")

# ---------------------------------------------------------------- МЕБЕЛЬ
def deco(kind, x, y, name, **kw):
    d = {"kind": kind, "x": x, "y": y, "name": name}
    d.update(kw)
    return d

house_decos = [
    # кухня
    deco(7, 1.5, 1.5, "Холодильник", rot=2, container="Холодильник"),
    deco(8, 3.5, 1.5, "Плита", rot=2),
    deco(14, 3.5, 1.5, "Кастрюля", solid=False),
    deco(13, 8.55, 5.5, "Кухонный шкаф", rot=2, container="Кухонный шкаф"),
    deco(1, 4.5, 5.5, "Кухонный стол", rx=1.1, ry=0.55),
    deco(11, 3.5, 6.9, "Стул"), deco(11, 5.5, 6.9, "Стул"),
    deco(9, 8.5, 7.5, "Полка с банками", rot=1, rx=0.28, ry=0.55),
    # лестничный зал
    deco(9, 10.4, 10.5, "Полка в холле", rot=3, container="Полка в коридоре", rx=0.28, ry=0.55),
    deco(15, 15.5, 10.5, "Вешалка", rot=0),
    deco(16, 12.5, 11.5, "Обувь", solid=False),
    deco(12, 15.5, 16.5, "Тумба", rot=0),
    # кабинет
    deco(9, 19.5, 1.5, "Книжный шкаф", rot=2), deco(9, 21.5, 1.5, "Книжный шкаф", rot=2),
    deco(1, 20.5, 4.5, "Стол"),
    deco(11, 20.5, 6.0, "Стул", rot=0),
    deco(5, 22.5, 7.5, "Шкаф", rot=0, hide={"label": "Шкаф в кабинете", "enter": [22, 6]}),
    deco(12, 23.5, 3.5, "Тумба", rot=1, container="Ящик стола"),
    # кладовая
    deco(9, 26.5, 1.5, "Стеллаж кладовой", rot=2, container="Стеллаж кладовой"),
    deco(9, 29.5, 4.5, "Стеллаж кладовой 2", rot=1, rx=0.28, ry=0.55),
    deco(3, 25.5, 6.5, "Ящик в кладовой", rot=0, container="Ящик в кладовой"),
    deco(3, 29.4, 1.5, "Большой ящик", rx=0.52, ry=0.48),
    deco(3, 29.4, 2.5, "Большой ящик 2", rx=0.52, ry=0.48),
    # столовая
    deco(9, 1.4, 10.5, "Буфет", rot=3, container="Буфет", rx=0.28, ry=0.55),
    deco(1, 4.5, 13.5, "Обеденный стол", rx=1.4, ry=0.65),
    deco(11, 3.5, 12.0, "Стул", rot=2), deco(11, 5.5, 12.0, "Стул", rot=2),
    deco(11, 3.5, 15.0, "Стул"), deco(11, 5.5, 15.0, "Стул"),
    deco(6, 7.6, 15.5, "Комод столовой", rot=1, container="Комод столовой", rx=0.32, ry=0.53),
    # ванная
    deco(21, 19.5, 15.5, "Ванна", rot=2, rx=0.9, ry=0.45),
    deco(22, 22.6, 10.5, "Туалет", rot=1, rx=0.36, ry=0.42),
    deco(6, 18.6, 10.5, "Шкафчик ванной", rot=3, container="Шкафчик ванной", rx=0.32, ry=0.53),
    deco(17, 21.5, 16.5, "Полотенца", solid=False),
    # бельевая
    deco(9, 26.5, 8.5, "Полка бельевая", rot=2, container="Полка бельевая"),
    deco(3, 29.5, 12.5, "Корзина белья", rx=0.42, ry=0.36),
    deco(9, 25.5, 15.5, "Полка бельевая 2", rot=3, rx=0.28, ry=0.55),
    # спальня
    deco(0, 2.8, 19.5, "Кровать", rot=0, hide={"label": "Под кроватью", "enter": [2, 21], "bed": True}),
    deco(12, 4.6, 18.5, "Ночной столик", rot=2),
    deco(6, 7.5, 19.5, "Комод в спальне", rot=1, container="Комод в спальне", rx=0.32, ry=0.53),
    deco(5, 7.5, 25.5, "Шкаф", rot=2, hide={"label": "Шкаф в спальне", "enter": [7, 24]}),
    deco(3, 1.5, 25.5, "Старый ящик", rot=0, container="Старый ящик"),
    deco(18, 7.5, 22.5, "Торшер"),
    # тайная кладовка
    deco(9, 1.5, 22.5, "Полка тайника", rot=3, container="Полка тайника", rx=0.28, ry=0.55),
    deco(3, 2.5, 24.5, "Сундук тайника", rot=0, container="Сундук тайника"),
    # гостиная
    deco(2, 13.5, 20.5, "Диван", rot=0),
    deco(19, 12.5, 26.5, "Камин", rot=0, rx=0.30, ry=0.55),
    deco(1, 15.5, 23.5, "Столик"),
    deco(10, 17.5, 23.5, "Телевизор", rot=0, container="Тумба под телевизор"),
    deco(6, 18.6, 19.5, "Комод в гостиной", rot=1, container="Комод в гостиной", rx=0.32, ry=0.53),
    deco(18, 10.5, 26.5, "Торшер"),
    # гостевая спальня
    deco(0, 22.8, 19.5, "Кровать гостей", rot=0),
    deco(5, 29.5, 19.5, "Шкаф", rot=1, hide={"label": "Шкаф в гостевой", "enter": [28, 19]}),
    deco(3, 29.5, 25.5, "Сундук в гостиной", rot=0, container="Сундук в гостиной"),
    deco(6, 21.5, 25.5, "Комод гостей", rot=3, rx=0.32, ry=0.53),
    # задний коридор
    deco(16, 14.5, 29.5, "Обувь", solid=False),
    deco(15, 10.5, 29.5, "Вешалка", rot=0),
    deco(3, 2.5, 28.5, "Ящик коридора", rot=0, container="Ящик коридора"),
]
attic_decos = [
    deco(3, 4.5, 5.5, "Старый сундук", rot=0, container="Старый сундук"),
    deco(9, 2.5, 9.5, "Полка с хламом", rot=3, container="Полка с хламом", rx=0.28, ry=0.55),
    deco(3, 14.5, 5.5, "Ящик на чердаке", rot=0, container="Ящик на чердаке"),
    deco(3, 18.5, 15.5, "Ящик у балки", rot=0, container="Ящик у балки"),
    deco(20, 20.5, 4.5, "Колыбель", rot=0),
    deco(5, 2.5, 13.5, "Старый шкаф", rot=3, hide={"label": "Старый шкаф", "enter": [3, 13]},
         rx=0.32, ry=0.66),
    deco(3, 6.5, 15.5, "Ящик"), deco(3, 8.5, 15.5, "Ящик 2"), deco(3, 6.5, 16.5, "Ящик 3"),
    deco(9, 21.5, 8.5, "Полка чердака", rot=1, rx=0.28, ry=0.55),
]
cellar_decos = [
    deco(3, 15.5, 15.5, "Ящик в подвале", rot=0, container="Ящик в подвале"),
    deco(3, 15.5, 16.5, "Ящик в подвале 2", rot=0, container="Ящик в подвале 2"),
    deco(9, 17.5, 9.5, "Полка подвала", rot=1, container="Полка подвала", rx=0.28, ry=0.55),
    deco(3, 3.5, 5.5, "Старый ящик подвала", rot=0, container="Старый ящик подвала"),
]
garage_decos = [
    deco(23, 7.5, 4.5, "Машина", rot=0, rx=2.1, ry=0.9),
    deco(4, 2.6, 10.5, "Верстак", rot=3, rx=0.36, ry=0.74),
    deco(9, 2.5, 13.5, "Стеллаж с инструментами", rot=3, container="Стеллаж с инструментами", rx=0.28, ry=0.55),
    deco(3, 13.5, 11.5, "Ящик у верстака", rot=0, container="Ящик у верстака"),
    deco(3, 13.5, 12.5, "Канистра с тряпками", rot=0, container="Канистра с тряпками"),
    deco(9, 13.5, 3.5, "Полка с красками", rot=1, container="Полка с красками", rx=0.28, ry=0.55),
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
        "KEY": "Холодильник", "CROWBAR": "Стеллаж кладовой", "NOTE": "Комод в спальне",
        "MILK": "Кухонный шкаф", "BANDAGE": "Шкафчик ванной",
        "BATTERY": ["Комод в гостиной", "Ящик стола"],
        "BOTTLE": ["Полка в коридоре", "Буфет"],
        "CROSSBOW": "Старый ящик",
        "DART": ["Ящик на чердаке", "Ящик у балки", "Полка подвала"],
        "CAR_KEY": "Комод столовой", "CAR_BATTERY": "Стеллаж с инструментами",
        "NOTE2": "Ящик у верстака", "PHOTO": "Ящик в подвале", "TEDDY": "Ящик в подвале 2",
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
         "lamps": [[4.5, 5.5], [13.0, 5.5], [20.5, 4.5], [27.5, 3.5], [4.5, 12.5],
                   [13.0, 13.5], [20.5, 13.0], [27.5, 12.0], [4.5, 22.0], [14.5, 22.0],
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
