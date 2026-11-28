class_name HousePlan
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
const PLAN := {
 "legend": {
  "#": 3,
  "W": 1,
  "P": 2,
  "L": 25,
  "T": 16,
  "A": 13,
  "B": 14,
  "R": 15,
  "~": 12,
  "M": 23,
  "H": 17,
  "C": 18,
  "G": 27,
  "D": 4,
  "F": 5
 },
 "floor": {
  ".": 0,
  ",": 21,
  "o": 22
 },
 "items": {
  "KEY": "Холодильник",
  "CROWBAR": "Стеллаж кладовой",
  "NOTE": "Комод в спальне",
  "MILK": "Кухонный шкаф",
  "BANDAGE": "Шкафчик ванной",
  "BATTERY": [
   "Комод в гостиной",
   "Ящик стола"
  ],
  "BOTTLE": [
   "Полка в коридоре",
   "Буфет"
  ],
  "CROSSBOW": "Старый ящик",
  "DART": [
   "Ящик на чердаке",
   "Ящик у балки",
   "Полка подвала"
  ],
  "CAR_KEY": "Комод столовой",
  "CAR_BATTERY": "Стеллаж с инструментами",
  "NOTE2": "Ящик у верстака",
  "PHOTO": "Ящик в подвале",
  "TEDDY": "Ящик в подвале 2"
 },
 "trap_spots": [
  [
   13,
   10
  ],
  [
   5,
   10
  ],
  [
   11,
   11
  ],
  [
   16,
   13
  ],
  [
   23,
   12
  ],
  [
   27,
   8
  ],
  [
   13,
   19
  ],
  [
   4,
   18
  ],
  [
   30,
   28
  ],
  [
   10,
   20
  ],
  [
   21,
   22
  ]
 ],
 "granny_start": {
  "lv": 0,
  "x": 24.5,
  "y": 25.5,
  "a": 3.1415926
 },
 "stairs": [
  {
   "id": "to_attic",
   "from_lv": 0,
   "to_lv": 1,
   "hole_from": [
    10,
    2,
    16,
    2
   ],
   "hole_to": [
    10,
    2,
    16,
    2
   ],
   "w_from": [
    10.0,
    2.5
   ],
   "w_to": [
    17.0,
    2.5
   ],
   "rise": 2.6,
   "run": 7.0,
   "nav_from": [
    10,
    3
   ],
   "nav_to": [
    18,
    2
   ],
   "verb": "Подняться на чердак",
   "noise": "лестница на чердак",
   "subtitle": "Ступени скрипят под ногами. Чердак близко."
  },
  {
   "id": "to_cellar",
   "from_lv": 0,
   "to_lv": 3,
   "hole_from": [
    3,
    2,
    8,
    2
   ],
   "hole_to": [
    3,
    2,
    8,
    2
   ],
   "w_from": [
    3.0,
    2.5
   ],
   "w_to": [
    9.0,
    2.5
   ],
   "rise": -2.6,
   "run": 6.0,
   "nav_from": [
    2,
    2
   ],
   "nav_to": [
    10,
    2
   ],
   "verb": "Спуститься в подвал",
   "noise": "лестница в подвал",
   "subtitle": "Холодный воздух пахнет сыростью и паутиной."
  },
  {
   "id": "to_garage",
   "from_lv": 0,
   "to_lv": 2,
   "door": true,
   "hole_from": [],
   "hole_to": [],
   "w_from": [
    31.9,
    28.5
   ],
   "w_to": [
    2.2,
    12.5
   ],
   "rise": 0.0,
   "run": 1.8,
   "nav_from": [
    30,
    28
   ],
   "nav_to": [
    2,
    12
   ],
   "verb": "Пройти в пристройку",
   "noise": "дверь в пристройку",
   "subtitle": ""
  }
 ],
 "rails": [
  {
   "lv": 1,
   "from": [
    10.05,
    3.08
   ],
   "to": [
    16.95,
    3.08
   ]
  },
  {
   "lv": 1,
   "from": [
    9.94,
    2.05
   ],
   "to": [
    9.94,
    2.95
   ]
  },
  {
   "lv": 0,
   "from": [
    3.05,
    3.1
   ],
   "to": [
    8.95,
    3.1
   ]
  },
  {
   "lv": 0,
   "from": [
    9.06,
    2.05
   ],
   "to": [
    9.06,
    2.95
   ]
  },
  {
   "lv": 0,
   "from": [
    13.05,
    3.1
   ],
   "to": [
    16.95,
    3.1
   ]
  }
 ],
 "levels": [
  {
   "id": 0,
   "name": "Дом Гренни",
   "w": 32,
   "h": 32,
   "origin": [
    0.0,
    0.0,
    0.0
   ],
   "map": [
    "PP~PPP~PPPWW~WW~WWP~PP~PPLLLLLLL",
    "P........PPPPPPPPW......P......L",
    "P..ooooooPoooooooW......P......~",
    "P........P.......W......D......L",
    "~........D.......W......P......~",
    "P........P.......D......P......L",
    "~........P.......W......P......L",
    "P........P.......W......PLLDLLLL",
    "P........P.......W......P......L",
    "PPPPPDPPPPWWWDWWWWPPPPPPP......L",
    "P........P.......W......T......~",
    "P........P.......W......T......L",
    "~........P...,,,.W......D......L",
    "P........D...,,,.D......T......~",
    "~........P...,,,.W......T......L",
    "P........P.......W......T......L",
    "P........P.......W......T......L",
    "PPPPDPPPPP.......WTTTDTTTLLDLLLL",
    "P........WWWWDWWWWPPP..........W",
    "P........P..........P..........W",
    "~........D..........P..........~",
    "P........P..,,,,,,..P..........W",
    "P........P..,,,,,,..D..........W",
    "~...,,,,.P..,,,,,,..P..........~",
    "P...,,,,.P..,,,,,,..P..........W",
    "P...,,,,.P..........P..........W",
    "P........P..........P..........W",
    "PPPPDPPPPPPPPPDPPPPPPWWWWDWWWWWW",
    "W..............................D",
    "W..............................W",
    "WWWWW~WWWW~WWWWFWWWW~WWWW~WWWWWW",
    "################################"
   ],
   "rooms": [
    "Кухня",
    "Лестничный зал",
    "Кабинет",
    "Кладовая",
    "Столовая",
    "Холл",
    "Ванная",
    "Бельевая",
    "Спальня",
    "Гостиная",
    "Гостевая спальня",
    "Задний коридор",
    "Тайная кладовка"
   ],
   "room_rects": [
    {
     "name": "Кухня",
     "x": 1,
     "y": 1,
     "w": 8,
     "h": 8
    },
    {
     "name": "Лестничный зал",
     "x": 10,
     "y": 1,
     "w": 7,
     "h": 8
    },
    {
     "name": "Кабинет",
     "x": 18,
     "y": 1,
     "w": 6,
     "h": 8
    },
    {
     "name": "Кладовая",
     "x": 25,
     "y": 1,
     "w": 6,
     "h": 6
    },
    {
     "name": "Столовая",
     "x": 1,
     "y": 10,
     "w": 8,
     "h": 7
    },
    {
     "name": "Холл",
     "x": 10,
     "y": 10,
     "w": 7,
     "h": 8
    },
    {
     "name": "Ванная",
     "x": 18,
     "y": 10,
     "w": 6,
     "h": 7
    },
    {
     "name": "Бельевая",
     "x": 25,
     "y": 8,
     "w": 6,
     "h": 9
    },
    {
     "name": "Спальня",
     "x": 1,
     "y": 18,
     "w": 8,
     "h": 9
    },
    {
     "name": "Гостиная",
     "x": 10,
     "y": 19,
     "w": 10,
     "h": 8
    },
    {
     "name": "Гостевая спальня",
     "x": 21,
     "y": 18,
     "w": 10,
     "h": 9
    },
    {
     "name": "Задний коридор",
     "x": 1,
     "y": 28,
     "w": 30,
     "h": 2
    },
    {
     "name": "Тайная кладовка",
     "x": 1,
     "y": 22,
     "w": 3,
     "h": 3
    }
   ],
   "decos": [
    {
     "kind": 7,
     "x": 1.5,
     "y": 1.5,
     "name": "Холодильник",
     "rot": 2,
     "container": "Холодильник"
    },
    {
     "kind": 8,
     "x": 3.5,
     "y": 1.5,
     "name": "Плита",
     "rot": 2
    },
    {
     "kind": 14,
     "x": 3.5,
     "y": 1.5,
     "name": "Кастрюля",
     "solid": false
    },
    {
     "kind": 13,
     "x": 8.55,
     "y": 5.5,
     "name": "Кухонный шкаф",
     "rot": 2,
     "container": "Кухонный шкаф"
    },
    {
     "kind": 1,
     "x": 4.5,
     "y": 5.5,
     "name": "Кухонный стол",
     "rx": 1.1,
     "ry": 0.55
    },
    {
     "kind": 11,
     "x": 3.5,
     "y": 6.9,
     "name": "Стул"
    },
    {
     "kind": 11,
     "x": 5.5,
     "y": 6.9,
     "name": "Стул"
    },
    {
     "kind": 9,
     "x": 8.5,
     "y": 7.5,
     "name": "Полка с банками",
     "rot": 1,
     "rx": 0.28,
     "ry": 0.55
    },
    {
     "kind": 9,
     "x": 10.4,
     "y": 10.5,
     "name": "Полка в холле",
     "rot": 3,
     "container": "Полка в коридоре",
     "rx": 0.28,
     "ry": 0.55
    },
    {
     "kind": 15,
     "x": 15.5,
     "y": 10.5,
     "name": "Вешалка",
     "rot": 0
    },
    {
     "kind": 16,
     "x": 12.5,
     "y": 11.5,
     "name": "Обувь",
     "solid": false
    },
    {
     "kind": 12,
     "x": 15.5,
     "y": 16.5,
     "name": "Тумба",
     "rot": 0
    },
    {
     "kind": 9,
     "x": 19.5,
     "y": 1.5,
     "name": "Книжный шкаф",
     "rot": 2
    },
    {
     "kind": 9,
     "x": 21.5,
     "y": 1.5,
     "name": "Книжный шкаф",
     "rot": 2
    },
    {
     "kind": 1,
     "x": 20.5,
     "y": 4.5,
     "name": "Стол"
    },
    {
     "kind": 11,
     "x": 20.5,
     "y": 6.0,
     "name": "Стул",
     "rot": 0
    },
    {
     "kind": 5,
     "x": 22.5,
     "y": 7.5,
     "name": "Шкаф",
     "rot": 0,
     "hide": {
      "label": "Шкаф в кабинете",
      "enter": [
       22,
       6
      ]
     }
    },
    {
     "kind": 12,
     "x": 23.5,
     "y": 3.5,
     "name": "Тумба",
     "rot": 1,
     "container": "Ящик стола"
    },
    {
     "kind": 9,
     "x": 26.5,
     "y": 1.5,
     "name": "Стеллаж кладовой",
     "rot": 2,
     "container": "Стеллаж кладовой"
    },
    {
     "kind": 9,
     "x": 29.5,
     "y": 4.5,
     "name": "Стеллаж кладовой 2",
     "rot": 1,
     "rx": 0.28,
     "ry": 0.55
    },
    {
     "kind": 3,
     "x": 25.5,
     "y": 6.5,
     "name": "Ящик в кладовой",
     "rot": 0,
     "container": "Ящик в кладовой"
    },
    {
     "kind": 3,
     "x": 29.4,
     "y": 1.5,
     "name": "Большой ящик",
     "rx": 0.52,
     "ry": 0.48
    },
    {
     "kind": 3,
     "x": 29.4,
     "y": 2.5,
     "name": "Большой ящик 2",
     "rx": 0.52,
     "ry": 0.48
    },
    {
     "kind": 9,
     "x": 1.4,
     "y": 10.5,
     "name": "Буфет",
     "rot": 3,
     "container": "Буфет",
     "rx": 0.28,
     "ry": 0.55
    },
    {
     "kind": 1,
     "x": 4.5,
     "y": 13.5,
     "name": "Обеденный стол",
     "rx": 1.4,
     "ry": 0.65
    },
    {
     "kind": 11,
     "x": 3.5,
     "y": 12.0,
     "name": "Стул",
     "rot": 2
    },
    {
     "kind": 11,
     "x": 5.5,
     "y": 12.0,
     "name": "Стул",
     "rot": 2
    },
    {
     "kind": 11,
     "x": 3.5,
     "y": 15.0,
     "name": "Стул"
    },
    {
     "kind": 11,
     "x": 5.5,
     "y": 15.0,
     "name": "Стул"
    },
    {
     "kind": 6,
     "x": 7.6,
     "y": 15.5,
     "name": "Комод столовой",
     "rot": 1,
     "container": "Комод столовой",
     "rx": 0.32,
     "ry": 0.53
    },
    {
     "kind": 21,
     "x": 19.5,
     "y": 15.5,
     "name": "Ванна",
     "rot": 2,
     "rx": 0.9,
     "ry": 0.45
    },
    {
     "kind": 22,
     "x": 22.6,
     "y": 10.5,
     "name": "Туалет",
     "rot": 1,
     "rx": 0.36,
     "ry": 0.42
    },
    {
     "kind": 6,
     "x": 18.6,
     "y": 10.5,
     "name": "Шкафчик ванной",
     "rot": 3,
     "container": "Шкафчик ванной",
     "rx": 0.32,
     "ry": 0.53
    },
    {
     "kind": 17,
     "x": 21.5,
     "y": 16.5,
     "name": "Полотенца",
     "solid": false
    },
    {
     "kind": 9,
     "x": 26.5,
     "y": 8.5,
     "name": "Полка бельевая",
     "rot": 2,
     "container": "Полка бельевая"
    },
    {
     "kind": 3,
     "x": 29.5,
     "y": 12.5,
     "name": "Корзина белья",
     "rx": 0.42,
     "ry": 0.36
    },
    {
     "kind": 9,
     "x": 25.5,
     "y": 15.5,
     "name": "Полка бельевая 2",
     "rot": 3,
     "rx": 0.28,
     "ry": 0.55
    },
    {
     "kind": 0,
     "x": 2.8,
     "y": 19.5,
     "name": "Кровать",
     "rot": 0,
     "hide": {
      "label": "Под кроватью",
      "enter": [
       2,
       21
      ],
      "bed": true
     }
    },
    {
     "kind": 12,
     "x": 4.6,
     "y": 18.5,
     "name": "Ночной столик",
     "rot": 2
    },
    {
     "kind": 6,
     "x": 7.5,
     "y": 19.5,
     "name": "Комод в спальне",
     "rot": 1,
     "container": "Комод в спальне",
     "rx": 0.32,
     "ry": 0.53
    },
    {
     "kind": 5,
     "x": 7.5,
     "y": 25.5,
     "name": "Шкаф",
     "rot": 2,
     "hide": {
      "label": "Шкаф в спальне",
      "enter": [
       7,
       24
      ]
     }
    },
    {
     "kind": 3,
     "x": 1.5,
     "y": 25.5,
     "name": "Старый ящик",
     "rot": 0,
     "container": "Старый ящик"
    },
    {
     "kind": 18,
     "x": 7.5,
     "y": 22.5,
     "name": "Торшер"
    },
    {
     "kind": 9,
     "x": 1.5,
     "y": 22.5,
     "name": "Полка тайника",
     "rot": 3,
     "container": "Полка тайника",
     "rx": 0.28,
     "ry": 0.55
    },
    {
     "kind": 3,
     "x": 2.5,
     "y": 24.5,
     "name": "Сундук тайника",
     "rot": 0,
     "container": "Сундук тайника"
    },
    {
     "kind": 2,
     "x": 13.5,
     "y": 20.5,
     "name": "Диван",
     "rot": 0
    },
    {
     "kind": 19,
     "x": 12.5,
     "y": 26.5,
     "name": "Камин",
     "rot": 0,
     "rx": 0.3,
     "ry": 0.55
    },
    {
     "kind": 1,
     "x": 15.5,
     "y": 23.5,
     "name": "Столик"
    },
    {
     "kind": 10,
     "x": 17.5,
     "y": 23.5,
     "name": "Телевизор",
     "rot": 0,
     "container": "Тумба под телевизор"
    },
    {
     "kind": 6,
     "x": 18.6,
     "y": 19.5,
     "name": "Комод в гостиной",
     "rot": 1,
     "container": "Комод в гостиной",
     "rx": 0.32,
     "ry": 0.53
    },
    {
     "kind": 18,
     "x": 10.5,
     "y": 26.5,
     "name": "Торшер"
    },
    {
     "kind": 0,
     "x": 22.8,
     "y": 19.5,
     "name": "Кровать гостей",
     "rot": 0
    },
    {
     "kind": 5,
     "x": 29.5,
     "y": 19.5,
     "name": "Шкаф",
     "rot": 1,
     "hide": {
      "label": "Шкаф в гостевой",
      "enter": [
       28,
       19
      ]
     }
    },
    {
     "kind": 3,
     "x": 29.5,
     "y": 25.5,
     "name": "Сундук в гостиной",
     "rot": 0,
     "container": "Сундук в гостиной"
    },
    {
     "kind": 6,
     "x": 21.5,
     "y": 25.5,
     "name": "Комод гостей",
     "rot": 3,
     "rx": 0.32,
     "ry": 0.53
    },
    {
     "kind": 16,
     "x": 14.5,
     "y": 29.5,
     "name": "Обувь",
     "solid": false
    },
    {
     "kind": 15,
     "x": 10.5,
     "y": 29.5,
     "name": "Вешалка",
     "rot": 0
    },
    {
     "kind": 3,
     "x": 2.5,
     "y": 28.5,
     "name": "Ящик коридора",
     "rot": 0,
     "container": "Ящик коридора"
    }
   ],
   "lamps": [
    [
     4.5,
     5.5
    ],
    [
     13.0,
     5.5
    ],
    [
     20.5,
     4.5
    ],
    [
     27.5,
     3.5
    ],
    [
     4.5,
     12.5
    ],
    [
     13.0,
     13.5
    ],
    [
     20.5,
     13.0
    ],
    [
     27.5,
     12.0
    ],
    [
     4.5,
     22.0
    ],
    [
     14.5,
     22.0
    ],
    [
     25.5,
     22.0
    ],
    [
     8.0,
     29.0
    ],
    [
     22.0,
     29.0
    ]
   ],
   "lamp_rooms": [
    0,
    1,
    2,
    3,
    4,
    5,
    6,
    7,
    8,
    9,
    10,
    11,
    11
   ],
   "webs": [],
   "spiders": [],
   "spawn": {
    "x": 15.5,
    "y": 28.5,
    "a": -1.5707963
   }
  },
  {
   "id": 1,
   "name": "Чердак",
   "w": 24,
   "h": 24,
   "origin": [
    0.0,
    2.6,
    0.0
   ],
   "map": [
    "######~######~######~###",
    "########################",
    "##........ooooooo.....##",
    "##.C..................##",
    "##..............B.....##",
    "##..............B.....##",
    "##..............B.....##",
    "##..............B.....##",
    "~#..............B.....#~",
    "##..............B.....##",
    "##....................##",
    "##BBBBBBBB....BBBBBBBB##",
    "##....................##",
    "##....................##",
    "##..........B.........##",
    "##..........B.........##",
    "~#..........B.........#~",
    "##..........B.........##",
    "##..........B.........##",
    "##..........B.........##",
    "##..........B.........##",
    "##..........B.........##",
    "########################",
    "########################"
   ],
   "rooms": [
    "Чердак"
   ],
   "room_rects": [
    {
     "name": "Чердак",
     "x": 2,
     "y": 2,
     "w": 20,
     "h": 20
    }
   ],
   "decos": [
    {
     "kind": 3,
     "x": 4.5,
     "y": 5.5,
     "name": "Старый сундук",
     "rot": 0,
     "container": "Старый сундук"
    },
    {
     "kind": 9,
     "x": 2.5,
     "y": 9.5,
     "name": "Полка с хламом",
     "rot": 3,
     "container": "Полка с хламом",
     "rx": 0.28,
     "ry": 0.55
    },
    {
     "kind": 3,
     "x": 14.5,
     "y": 5.5,
     "name": "Ящик на чердаке",
     "rot": 0,
     "container": "Ящик на чердаке"
    },
    {
     "kind": 3,
     "x": 18.5,
     "y": 15.5,
     "name": "Ящик у балки",
     "rot": 0,
     "container": "Ящик у балки"
    },
    {
     "kind": 20,
     "x": 20.5,
     "y": 4.5,
     "name": "Колыбель",
     "rot": 0
    },
    {
     "kind": 5,
     "x": 2.5,
     "y": 13.5,
     "name": "Старый шкаф",
     "rot": 3,
     "hide": {
      "label": "Старый шкаф",
      "enter": [
       3,
       13
      ]
     },
     "rx": 0.32,
     "ry": 0.66
    },
    {
     "kind": 3,
     "x": 6.5,
     "y": 15.5,
     "name": "Ящик"
    },
    {
     "kind": 3,
     "x": 8.5,
     "y": 15.5,
     "name": "Ящик 2"
    },
    {
     "kind": 3,
     "x": 6.5,
     "y": 16.5,
     "name": "Ящик 3"
    },
    {
     "kind": 9,
     "x": 21.5,
     "y": 8.5,
     "name": "Полка чердака",
     "rot": 1,
     "rx": 0.28,
     "ry": 0.55
    }
   ],
   "lamps": [
    [
     7.5,
     5.0
    ],
    [
     15.5,
     8.0
    ],
    [
     17.5,
     15.0
    ],
    [
     5.5,
     17.5
    ],
    [
     11.5,
     11.5
    ]
   ],
   "lamp_rooms": [
    0,
    0,
    0,
    0,
    0
   ],
   "webs": [
    [
     11,
     15,
     3,
     3
    ],
    [
     3,
     17,
     3,
     2
    ],
    [
     18,
     3,
     2,
     2
    ]
   ],
   "spiders": [],
   "spawn": {
    "x": 18.0,
    "y": 2.5,
    "a": -1.5707963
   }
  },
  {
   "id": 2,
   "name": "Пристройка",
   "w": 16,
   "h": 16,
   "origin": [
    32.0,
    0.0,
    16.0
   ],
   "map": [
    "####~######~####",
    "################",
    "##............##",
    "##............##",
    "##............##",
    "##............##",
    "##............#~",
    "##............##",
    "##............##",
    "##............##",
    "##............#~",
    "##............##",
    "..............##",
    "##............##",
    "#####GGGGGG#####",
    "################"
   ],
   "rooms": [
    "Пристройка-гараж"
   ],
   "room_rects": [
    {
     "name": "Пристройка-гараж",
     "x": 2,
     "y": 2,
     "w": 12,
     "h": 12
    }
   ],
   "decos": [
    {
     "kind": 23,
     "x": 7.5,
     "y": 4.5,
     "name": "Машина",
     "rot": 0,
     "rx": 2.1,
     "ry": 0.9
    },
    {
     "kind": 4,
     "x": 2.6,
     "y": 10.5,
     "name": "Верстак",
     "rot": 3,
     "rx": 0.36,
     "ry": 0.74
    },
    {
     "kind": 9,
     "x": 2.5,
     "y": 13.5,
     "name": "Стеллаж с инструментами",
     "rot": 3,
     "container": "Стеллаж с инструментами",
     "rx": 0.28,
     "ry": 0.55
    },
    {
     "kind": 3,
     "x": 13.5,
     "y": 11.5,
     "name": "Ящик у верстака",
     "rot": 0,
     "container": "Ящик у верстака"
    },
    {
     "kind": 3,
     "x": 13.5,
     "y": 12.5,
     "name": "Канистра с тряпками",
     "rot": 0,
     "container": "Канистра с тряпками"
    },
    {
     "kind": 9,
     "x": 13.5,
     "y": 3.5,
     "name": "Полка с красками",
     "rot": 1,
     "container": "Полка с красками",
     "rx": 0.28,
     "ry": 0.55
    }
   ],
   "lamps": [
    [
     7.5,
     8.5
    ],
    [
     11.5,
     3.5
    ]
   ],
   "lamp_rooms": [
    0,
    0
   ],
   "webs": [],
   "spiders": [],
   "spawn": {
    "x": 2.5,
    "y": 12.5,
    "a": 0.0
   }
  },
  {
   "id": 3,
   "name": "Паучий подвал",
   "w": 20,
   "h": 20,
   "origin": [
    0.0,
    -2.6,
    0.0
   ],
   "map": [
    "####################",
    "####################",
    "##.oooooo.........##",
    "##................##",
    "##................##",
    "##................##",
    "##....B.....B.....##",
    "##................##",
    "##....B.....B.....##",
    "##................##",
    "##....B.....B.....##",
    "##................##",
    "##................##",
    "##................##",
    "##....B.....B.....##",
    "##................##",
    "##................##",
    "##................##",
    "####################",
    "####################"
   ],
   "rooms": [
    "Паучий подвал"
   ],
   "room_rects": [
    {
     "name": "Паучий подвал",
     "x": 2,
     "y": 2,
     "w": 16,
     "h": 16
    }
   ],
   "decos": [
    {
     "kind": 3,
     "x": 15.5,
     "y": 15.5,
     "name": "Ящик в подвале",
     "rot": 0,
     "container": "Ящик в подвале"
    },
    {
     "kind": 3,
     "x": 15.5,
     "y": 16.5,
     "name": "Ящик в подвале 2",
     "rot": 0,
     "container": "Ящик в подвале 2"
    },
    {
     "kind": 9,
     "x": 17.5,
     "y": 9.5,
     "name": "Полка подвала",
     "rot": 1,
     "container": "Полка подвала",
     "rx": 0.28,
     "ry": 0.55
    },
    {
     "kind": 3,
     "x": 3.5,
     "y": 5.5,
     "name": "Старый ящик подвала",
     "rot": 0,
     "container": "Старый ящик подвала"
    }
   ],
   "lamps": [
    [
     10.5,
     9.5
    ],
    [
     5.5,
     15.5
    ],
    [
     9.5,
     3.5
    ]
   ],
   "lamp_rooms": [
    0,
    0,
    0
   ],
   "webs": [
    [
     4,
     4,
     3,
     3
    ],
    [
     11,
     4,
     4,
     3
    ],
    [
     4,
     9,
     3,
     3
    ],
    [
     10,
     11,
     3,
     3
    ],
    [
     14,
     14,
     3,
     3
    ]
   ],
   "spiders": [
    [
     7.5,
     6.5
    ],
    [
     13.5,
     10.5
    ],
    [
     9.5,
     14.5
    ]
   ],
   "spawn": {
    "x": 10.5,
    "y": 3.5,
    "a": 0.0
   }
  }
 ]
}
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
