"""Баннер Google Play 1024×500 (T-71) в стиле «Стекло и медь»: слева иконка, название
и одна строка, справа поле с водой (кадр игры в высоком разрешении).
    python3 tools/make_store_banner.py <кадр tab10_<язык>_1_game.png> <иконка_512.png> <выход.png> ru|az|tr|en
RGB без прозрачности (требование Google Play)."""
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

shot, icon_p, out, lang = sys.argv[1:5]
TITLE = {"ru": "Давление", "az": "Təzyiq", "tr": "Basınç", "en": "Pipe Pressure"}[lang]
LINE = {"ru": "Крути трубы — держи напор", "az": "Boruları fırlat — təzyiqi saxla", "tr": "Boruları çevir — basıncı koru", "en": "Turn the pipes — keep the pressure"}[lang]
W, H = 1024, 500
FONT = "assets/fonts/NotoSans-SemiBold.ttf"
TEXT, DIM, OUTLINE, COPPER = (255, 243, 220), (169, 196, 224), (13, 20, 32), (208, 138, 72)

bg = Image.new("RGB", (W, H))
d = ImageDraw.Draw(bg)
for x in range(W):
    t = x / W
    d.line([(x, 0), (x, H)], fill=(int(31 * (1 - t) + 18 * t), int(45 * (1 - t) + 27 * t), int(66 * (1 - t) + 42 * t)))
# поле с водой справа
g = Image.open(shot).convert("RGB")
board = g.crop((90, 715, 1190, 1884))
board = board.resize((int(board.width * (H + 40) / board.height), H + 40), Image.LANCZOS)
bx = W - board.width + 30
fade = Image.new("L", board.size, 255)
fd = ImageDraw.Draw(fade)
for x in range(180):
    fd.line([(x, 0), (x, board.height)], fill=int(255 * x / 180))
bg.paste(board, (bx, -20), fade)
# иконка
ic = Image.open(icon_p).convert("RGBA").resize((176, 176), Image.LANCZOS)
m = Image.new("L", ic.size, 0)
ImageDraw.Draw(m).rounded_rectangle([0, 0, 175, 175], radius=38, fill=255)
sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
ImageDraw.Draw(sh).rounded_rectangle([56, 74, 236, 254], radius=40, fill=(0, 0, 0, 150))
sh = sh.filter(ImageFilter.GaussianBlur(10))
bg.paste(sh, (0, 0), sh)
bg.paste(ic, (52, 62), m)
d = ImageDraw.Draw(bg)
size = 84
while True:
    f = ImageFont.truetype(FONT, size)
    if d.textlength(TITLE, font=f) <= 470 or size <= 48:
        break
    size -= 2
d.text((56, 280 + 4), TITLE, font=f, fill=OUTLINE)
d.text((52, 280), TITLE, font=f, fill=TEXT)
f2 = ImageFont.truetype(FONT, 30)
while d.textlength(LINE, font=f2) > 470:
    f2 = ImageFont.truetype(FONT, f2.size - 1)
y2 = 280 + int(size * 1.32)
d.rounded_rectangle([52, y2, 112, y2 + 6], radius=3, fill=COPPER)
d.text((52, y2 + 18), LINE, font=f2, fill=DIM)
bg.save(out, optimize=False)
