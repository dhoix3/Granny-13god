#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Схема фиксированной планировки дома: docs/screenshots/plan_level*.png.

Читает const PLAN из scripts/house_plan.gd (тот же блок, что logic_check)
и рисует вид сверху: стены, комнаты, двери, люки, мебель, предметы,
капканы, спавны. Запуск: python3 tools/draw_plan.py
"""
import json
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "tests"))
from logic_check import load_plan, Level, SOLID, FLOOR, RUG, HOLE, DOOR, FRONT  # noqa: E402

try:
    from PIL import Image, ImageDraw, ImageFont
except ImportError:
    print("нужен Pillow: pip install --break-system-packages pillow")
    sys.exit(1)

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "docs", "screenshots")
S = 26  # пикселей на плитку

ITEM_TAGS = {"KEY": "К", "CROWBAR": "М", "NOTE": "З", "MILK": "мл", "BATTERY": "Б",
             "BANDAGE": "бн", "BOTTLE": "бт", "CROSSBOW": "А", "DART": "С",
             "CAR_KEY": "ТК", "CAR_BATTERY": "АК", "NOTE2": "З2", "PHOTO": "Ф",
             "TEDDY": "Т"}


def level_image(lv, plan):
    w, h = lv.w * S + 180, lv.h * S + 40
    img = Image.new("RGB", (w, h), (14, 14, 18))
    dr = ImageDraw.Draw(img)
    try:
        font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 13)
        font_s = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 11)
    except Exception:
        font = font_s = ImageFont.load_default()

    # полы и стены
    palette = {"wood": (58, 42, 30), "rug": (74, 34, 38), "hole": (10, 8, 10),
               "wall": (86, 82, 88), "special": (46, 60, 74)}
    for y in range(lv.h):
        for x in range(lv.w):
            t = lv.tile(x, y)
            px, py = x * S, y * S
            if t in (FLOOR, RUG):
                c = palette["rug"] if t == RUG else palette["wood"]
                dr.rectangle([px, py, px + S - 1, py + S - 1], fill=c)
                if t == RUG:
                    dr.rectangle([px + 3, py + 3, px + S - 4, py + S - 4], outline=(96, 44, 48))
            elif t == HOLE:
                dr.rectangle([px, py, px + S - 1, py + S - 1], fill=palette["hole"])
                dr.rectangle([px + 1, py + 1, px + S - 2, py + S - 2], outline=(70, 62, 40))
            elif t in (DOOR, FRONT):
                dr.rectangle([px, py, px + S - 1, py + S - 1], fill=palette["wood"])
                c = (212, 168, 64) if t == FRONT else (150, 104, 60)
                dr.rectangle([px + 2, py + 2, px + S - 3, py + S - 3], fill=c)
            elif SOLID[t]:
                # стены разных типов: окно — синеватое, остальное — серый кирпич
                c = (52, 74, 96) if t == 12 else palette["wall"]
                dr.rectangle([px, py, px + S - 1, py + S - 1], fill=c)
                dr.line([px, py + S - 1, px + S, py + S - 1], fill=(30, 30, 34))
                dr.line([px + S - 1, py, px + S - 1, py + S], fill=(30, 30, 34))

    # мебель (контур), укрытия (кружок), контейнеры
    for d in lv.dec:
        kind = int(d.get("kind", -1))
        cx, cy = d["x"] * S, d["y"] * S
        # настенные деки и пятна — свои маркеры (аудит C7)
        if kind == 30:  # штора: полоса ткани у стены
            edge = {0: (cy + 0.5 * S - 6, cy + 0.5 * S - 1),
                    2: (cy - 0.5 * S + 1, cy - 0.5 * S + 6)}.get(int(d.get("rot", 0)))
            if edge:
                dr.rectangle([cx - 0.62 * S, edge[0], cx + 0.62 * S, edge[1]], fill=(140, 60, 66))
            else:
                ex = (cx - 0.5 * S + 1, cx - 0.5 * S + 6) if int(d.get("rot", 0)) == 3 \
                    else (cx + 0.5 * S - 6, cx + 0.5 * S - 1)
                dr.rectangle([ex[0], cy - 0.62 * S, ex[1], cy + 0.62 * S], fill=(140, 60, 66))
            continue
        if kind == 31:  # картина: золотистый прямоугольник у стены
            rot = int(d.get("rot", 0))
            if rot in (0, 2):
                yy = cy - 0.5 * S + 1 if rot == 2 else cy + 0.5 * S - 8
                dr.rectangle([cx - 0.5 * S + 5, yy, cx + 0.5 * S - 5, yy + 7],
                             outline=(200, 170, 90), width=2)
            else:
                xx = cx - 0.5 * S + 1 if rot == 3 else cx + 0.5 * S - 8
                dr.rectangle([xx, cy - 0.5 * S + 5, xx + 7, cy + 0.5 * S - 5],
                             outline=(200, 170, 90), width=2)
            continue
        if kind == 32:  # пятно: тёмный эллипс на полу
            dr.ellipse([cx - 0.45 * S, cy - 0.35 * S, cx + 0.45 * S, cy + 0.35 * S],
                       fill=(30, 25, 22))
            continue
        rx = d.get("rx") or 0.5
        ry = d.get("ry") or 0.5
        # нечётный rot (1/3): мебель развёрнута — оси меняются местами
        if int(d.get("rot", 0)) % 2 == 1:
            rx, ry = ry, rx
        if d.get("solid", True):
            dr.rectangle([cx - rx * S, cy - ry * S, cx + rx * S, cy + ry * S],
                         outline=(120, 120, 140), width=2)
        if "container" in d:
            dr.rectangle([cx - 3, cy - 3, cx + 3, cy + 3], fill=(120, 120, 140))
        if "hide" in d:
            dr.ellipse([cx - 5, cy - 5, cx + 5, cy + 5], outline=(70, 130, 200), width=2)

    # шахты лестниц (из плана) + направление марша
    for s in plan["stairs"]:
        for key, slv in (("hole_from", s["from_lv"]), ("hole_to", s["to_lv"])):
            if int(slv) != lv.id or not s[key]:
                continue
            x0, y0, x1, y1 = s[key]
            dr.rectangle([x0 * S + 2, y0 * S + 2, (x1 + 1) * S - 3, (y1 + 1) * S - 3],
                         outline=(64, 200, 210), width=3)
            for xx in range(x0, x1 + 1):
                px = xx * S + S // 2
                dr.line([px, y0 * S + 6, px, (y1 + 1) * S - 6], fill=(64, 200, 210), width=1)
            # стрелка направления марша (w_from -> w_to)
            ax, ay = float(s["w_from"][0]) * S, float(s["w_from"][1]) * S
            bx, by = float(s["w_to"][0]) * S, float(s["w_to"][1]) * S
            dr.line([ax, ay, bx, by], fill=(64, 220, 240), width=2)
            dr.polygon([(bx, by), (bx - (bx - ax) * 0.06 + (by - ay) * 0.03,
                        by - (by - ay) * 0.06 - (bx - ax) * 0.03),
                        (bx - (bx - ax) * 0.06 - (by - ay) * 0.03,
                        by - (by - ay) * 0.06 + (bx - ax) * 0.03)], fill=(64, 220, 240))
    # ворота гаража (тайл 27)
    for y in range(lv.h):
        for x in range(lv.w):
            if lv.tile(x, y) == 27:
                px, py = x * S, y * S
                dr.rectangle([px + 2, py + S // 2 - 2, px + S - 3, py + S // 2 + 2],
                             fill=(230, 180, 60))

    # предметы: буква в контейнере
    for iname, target in plan["items"].items():
        labels = target if isinstance(target, list) else [target]
        for label in labels:
            for d in lv.dec:
                if d.get("container") == label:
                    cx, cy = int(d["x"]) * S + S // 2, int(d["y"]) * S + S // 2
                    tag = ITEM_TAGS.get(iname, "?")
                    dr.rectangle([cx - 9, cy - 8, cx + 9, cy + 8], fill=(190, 150, 30))
                    dr.text((cx - 6, cy - 7), tag, fill=(20, 16, 8), font=font_s)

    # капканы (дом, уровень 0)
    if lv.id == 0:
        for s in plan["trap_spots"]:
            cx, cy = s[0] * S + S // 2, s[1] * S + S // 2
            dr.line([cx - 7, cy - 7, cx + 7, cy + 7], fill=(220, 60, 50), width=3)
            dr.line([cx - 7, cy + 7, cx + 7, cy - 7], fill=(220, 60, 50), width=3)

    # спавны
    sp = lv.spawn
    cx, cy = int(sp["x"]) * S + S // 2, int(sp["y"]) * S + S // 2
    dr.ellipse([cx - 8, cy - 8, cx + 8, cy + 8], fill=(60, 200, 90))
    dr.text((cx - 6, cy - 8), "И", fill=(0, 0, 0), font=font_s)
    if lv.id == 0:
        gs = plan["granny_start"]
        cx, cy = int(gs["x"]) * S + S // 2, int(gs["y"]) * S + S // 2
        dr.ellipse([cx - 8, cy - 8, cx + 8, cy + 8], fill=(200, 60, 160))
        dr.text((cx - 6, cy - 8), "Б", fill=(0, 0, 0), font=font_s)

    # имена комнат
    for r in lv.rooms:
        cx, cy = (r["x"] + r["w"] / 2.0) * S, (r["y"] + r["h"] / 2.0) * S
        dr.text((cx - len(r["name"]) * 3.4, cy), r["name"], fill=(235, 225, 205), font=font)

    # легенда
    lx = lv.w * S + 12
    legend = [
        ("стена/окно", (86, 82, 88)), ("дверь", (150, 104, 60)), ("входная", (212, 168, 64)),
        ("шахта лестницы", (64, 200, 210)), ("предмет", (190, 150, 30)), ("капкан", (220, 60, 50)),
        ("спавн игрока", (60, 200, 90)), ("старт Гренни", (200, 60, 160)),
        ("штора", (140, 60, 66)), ("картина", (200, 170, 90)), ("пятно", (30, 25, 22)),
    ]
    dr.text((lx, 16), lv.name, fill=(240, 230, 210), font=font)
    yy = 44
    for name, c in legend:
        dr.rectangle([lx, yy, lx + 14, yy + 10], fill=c)
        dr.text((lx + 20, yy - 1), name, fill=(200, 200, 200), font=font_s)
        yy += 20
    return img


def main():
    plan = load_plan()
    os.makedirs(OUT, exist_ok=True)
    imgs = [level_image(Level(d, plan), plan) for d in plan["levels"]]
    for i, im in enumerate(imgs):
        p = os.path.join(OUT, "plan_level%d.png" % i)
        im.save(p)
        print("saved", p, im.size)
    # сводный лист 2x2
    pad = 24
    cw = max(im.width for im in imgs)
    ch = max(im.height for im in imgs)
    sheet = Image.new("RGB", (cw * 2 + pad * 3, ch * 2 + pad * 3), (8, 8, 10))
    pos = [(pad, pad), (cw + pad * 2, pad), (pad, ch + pad * 2), (cw + pad * 2, ch + pad * 2)]
    for im, p in zip(imgs, pos):
        sheet.paste(im, p)
    out = os.path.join(OUT, "plan_overview.png")
    sheet.save(out)
    print("saved", out, sheet.size)


if __name__ == "__main__":
    main()
