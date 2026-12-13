#!/usr/bin/env python3
"""Шрифт с одним цветным знаком — золотой монетой (U+E000, COLR v0 + CPAL).

Нужен как fallback к основному шрифту: монета встаёт прямо в текст
(«Подсказка · 20 🪙») в Label, Button, draw_string — везде одинаково.
Цветной знак Godot не перекрашивает цветом текста (modulate_color_glyphs=false),
поэтому монета остаётся золотой и на тёмной, и на белой надписи.

Рисунок — те же пиксели 8×8, что у Themes.small("coin").
Запуск:  python3 tools/make_coin_font.py   (нужен fonttools)
Выход:   assets/fonts/coin.ttf
"""
import math
import os
import sys

from fontTools.colorLib.builder import buildCOLR, buildCPAL
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

CODEPOINT = 0xE000
UPM = 1000
PX = 105           # один пиксель монеты в единицах шрифта: 8 px = 840, чуть выше заглавной Noto Sans (714)
SIDE = 50          # поля слева и справа
LIFT = -70         # монета чуть опущена под базовую линию — центр на уровне середины цифр

COLORS = [  # RGBA 0..1, как в game/ui/themes.gd
    (0xB8 / 255, 0x86 / 255, 0x2B / 255, 1.0),  # ободок
    (0xF2 / 255, 0xC1 / 255, 0x4E / 255, 1.0),  # золото
    (0xFF / 255, 0xF1 / 255, 0xB8 / 255, 1.0),  # блик
]


def pixels(r: float) -> list:
    return [(x, y) for y in range(8) for x in range(8) if math.hypot(x - 3.5, y - 3.5) <= r]


def glyph(px: list):
    """Пиксели (x вправо, y вниз) → контуры. Соседние пиксели строки сливаются в один прямоугольник."""
    pen = TTGlyphPen(None)
    rows = {}
    for x, y in px:
        rows.setdefault(y, []).append(x)
    for y, xs in sorted(rows.items()):
        xs.sort()
        start = prev = xs[0]
        for x in xs[1:] + [None]:
            if x is not None and x == prev + 1:
                prev = x
                continue
            x0, x1 = SIDE + start * PX, SIDE + (prev + 1) * PX
            y1 = LIFT + (8 - y) * PX       # верх
            y0 = LIFT + (7 - y) * PX       # низ
            pen.moveTo((x0, y0))           # по часовой — заливка в TrueType
            pen.lineTo((x0, y1))
            pen.lineTo((x1, y1))
            pen.lineTo((x1, y0))
            pen.closePath()
            if x is not None:
                start = prev = x
    return pen.glyph()


def main() -> None:
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    out = os.path.join(root, "assets", "fonts", "coin.ttf")
    rim, gold, shine = pixels(3.7), pixels(2.8), [(3, 3)]
    names = [".notdef", "coin", "coin.rim", "coin.gold", "coin.shine"]
    empty = TTGlyphPen(None).glyph()
    glyphs = {".notdef": empty, "coin": glyph(rim), "coin.rim": glyph(rim),
              "coin.gold": glyph(gold), "coin.shine": glyph(shine)}
    adv = 2 * SIDE + 8 * PX
    fb = FontBuilder(UPM, isTTF=True)
    fb.setupGlyphOrder(names)
    fb.setupCharacterMap({CODEPOINT: "coin"})
    fb.setupGlyf(glyphs)
    fb.setupHorizontalMetrics({n: (adv if n != ".notdef" else 500, SIDE) for n in names})
    fb.setupHorizontalHeader(ascent=1069, descent=-293)
    fb.setupNameTable({"familyName": "Pipe Pressure Coin", "styleName": "Regular"})
    fb.setupOS2(sTypoAscender=1069, sTypoDescender=-293, usWinAscent=1069, usWinDescent=293,
                sCapHeight=8 * PX, sxHeight=6 * PX)
    fb.setupPost()
    fb.font["CPAL"] = buildCPAL([COLORS])
    fb.font["COLR"] = buildCOLR({"coin": [("coin.rim", 0), ("coin.gold", 1), ("coin.shine", 2)]}, version=0)
    fb.save(out)
    print("saved", out, os.path.getsize(out), "bytes")


if __name__ == "__main__":
    sys.exit(main())
