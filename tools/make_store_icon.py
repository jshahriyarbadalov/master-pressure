"""Иконка «Давления» в стиле «Стекло и медь» (T-71): стеклянный угол трубы с водой,
медные хомуты и манометр. Рисуется вектором (cairo), без пиксельной лесенки.
    python3 tools/make_store_icon.py <размер> <выход.png> [--fg|--bg|--round]
  без флага — квадрат на всю площадь (Google Play сам скругляет углы);
  --fg / --bg — передний план и фон адаптивной иконки Android (432×432, зона 66%)."""
import math
import sys
import cairocffi as cairo

OUT = sys.argv[2]
S = int(sys.argv[1])
MODE = sys.argv[3] if len(sys.argv) > 3 else ""

def hexc(h, a=1.0):
    h = h.lstrip("#")
    return (int(h[0:2], 16) / 255, int(h[2:4], 16) / 255, int(h[4:6], 16) / 255, a)

OUTLINE, GLASS, SHINE = hexc("0d1420"), hexc("2c4766"), hexc("d6ecff")
WATER, WATER_HI = hexc("3fb1ff"), hexc("9fdcff")
COPPER, COPPER_HI, COPPER_LO = hexc("d08a48"), hexc("f3c27f"), hexc("8a5326")
CREAM, RED, GREEN = hexc("fff3dc"), hexc("ff4d6d"), hexc("4cc38a")

surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, S, S)
cr = cairo.Context(surf)
k = S / 512.0
if MODE == "--fg":  # адаптивная иконка: рисунок в безопасной зоне (66%) по центру
    cr.translate(S * 0.17, S * 0.17)
    k = S * 0.66 / 512.0
cr.scale(k, k)


def background():
    g = cairo.RadialGradient(256, 210, 40, 256, 256, 380)
    g.add_color_stop_rgba(0, *hexc("2a3d58"))
    g.add_color_stop_rgba(1, *hexc("0f1724"))
    cr.set_source(g)
    cr.rectangle(-200, -200, 912, 912)
    cr.fill()
    # плитки поля — едва заметная сетка
    cr.set_source_rgba(1, 1, 1, 0.035)
    for i in range(-1, 5):
        for j in range(-1, 5):
            if (i + j) % 2 == 0:
                cr.rectangle(i * 128, j * 128, 128, 128)
    cr.fill()


def pipe_path():
    cr.move_to(150, -60)
    cr.line_to(150, 250)
    cr.arc_negative(290, 250, 140, math.pi, math.pi / 2)
    cr.line_to(600, 390)


def stroke(width, rgba, cap=cairo.LINE_CAP_BUTT):
    pipe_path()
    cr.set_line_width(width)
    cr.set_line_cap(cap)
    cr.set_line_join(cairo.LINE_JOIN_ROUND)
    cr.set_source_rgba(*rgba)
    cr.stroke()


def clamp(x, y, vertical):
    w, h = (128, 34) if not vertical else (34, 128)
    cr.rectangle(x - w / 2 - 6, y - h / 2 - 6, w + 12, h + 12)
    cr.set_source_rgba(*OUTLINE)
    cr.fill()
    g = cairo.LinearGradient(x - w / 2, y - h / 2, x + w / 2, y + h / 2) if vertical else cairo.LinearGradient(x, y - h / 2, x, y + h / 2)
    g.add_color_stop_rgba(0, *COPPER_HI)
    g.add_color_stop_rgba(0.45, *COPPER)
    g.add_color_stop_rgba(1, *COPPER_LO)
    cr.rectangle(x - w / 2, y - h / 2, w, h)
    cr.set_source(g)
    cr.fill()
    for b in (-1, 1):  # болты
        bx, by = (x + b * 44, y) if not vertical else (x, y + b * 44)
        cr.arc(bx, by, 7, 0, 2 * math.pi)
        cr.set_source_rgba(*COPPER_LO)
        cr.fill()


def gauge(cx, cy, r):
    cr.arc(cx, cy, r + 12, 0, 2 * math.pi)
    cr.set_source_rgba(*OUTLINE)
    cr.fill()
    g = cairo.LinearGradient(cx, cy - r, cx, cy + r)
    g.add_color_stop_rgba(0, *COPPER_HI)
    g.add_color_stop_rgba(1, *COPPER_LO)
    cr.arc(cx, cy, r + 4, 0, 2 * math.pi)
    cr.set_source(g)
    cr.fill()
    cr.arc(cx, cy, r - 6, 0, 2 * math.pi)
    cr.set_source_rgba(*CREAM)
    cr.fill()
    a0, a1 = math.radians(140), math.radians(400)
    cr.set_line_width(14)
    for (s, e, col) in ((0.0, 0.62, GREEN), (0.62, 0.82, hexc("f2c14e")), (0.82, 1.0, RED)):
        cr.arc(cx, cy, r - 24, a0 + (a1 - a0) * s, a0 + (a1 - a0) * e)
        cr.set_source_rgba(*col)
        cr.stroke()
    cr.set_line_width(4)
    cr.set_source_rgba(*OUTLINE)
    for t in range(9):
        a = a0 + (a1 - a0) * t / 8
        cr.move_to(cx + math.cos(a) * (r - 40), cy + math.sin(a) * (r - 40))
        cr.line_to(cx + math.cos(a) * (r - 52), cy + math.sin(a) * (r - 52))
        cr.stroke()
    a = a0 + (a1 - a0) * 0.5  # стрелка — в зелёной зоне, напор в норме
    cr.set_line_width(10)
    cr.set_line_cap(cairo.LINE_CAP_ROUND)
    cr.move_to(cx, cy)
    cr.line_to(cx + math.cos(a) * (r - 30), cy + math.sin(a) * (r - 30))
    cr.set_source_rgba(*RED)
    cr.stroke()
    cr.arc(cx, cy, 13, 0, 2 * math.pi)
    cr.set_source_rgba(*OUTLINE)
    cr.fill()


if MODE != "--fg":
    background()
if MODE != "--bg":
    stroke(176, OUTLINE)            # тёмный контур трубы
    stroke(144, GLASS)              # стекло
    stroke(150 * 0.62, WATER)       # вода внутри
    # блики по течению
    cr.set_dash([34, 30], 0)
    stroke(10, WATER_HI)
    cr.set_dash([], 0)
    # блик стекла сбоку
    cr.save()
    cr.translate(-46, 0)
    cr.move_to(150, -60)
    cr.line_to(150, 250)
    cr.set_line_width(8)
    cr.set_source_rgba(*SHINE[:3], 0.55)
    cr.stroke()
    cr.restore()
    for (bx, by, br) in ((150, 120, 11), (166, 190, 7), (400, 384, 10), (470, 398, 6), (225, 330, 8)):  # пузырьки
        cr.arc(bx, by, br, 0, 2 * math.pi)
        cr.set_source_rgba(1, 1, 1, 0.75)
        cr.fill()
    # шейка манометра: врезка в трубу
    cr.rectangle(352 - 22, 250, 44, 80)
    cr.set_source_rgba(*OUTLINE)
    cr.fill()
    cr.rectangle(352 - 14, 250, 28, 76)
    cr.set_source_rgba(*COPPER)
    cr.fill()
    clamp(150, 52, False)
    clamp(470, 390, True)
    gauge(352, 168, 104)
surf.write_to_png(OUT)
