"""Баннер Google Play 1024×500 из скриншота игры и иконки (T-27).
   python3 tools/make_feature_graphic.py store/ru-RU/screenshots/2_game.png store/feature_graphic.png"""
import sys
from PIL import Image, ImageDraw, ImageFont, ImageEnhance

shot, out = sys.argv[1], sys.argv[2]
W, H = 1024, 500
bg = Image.new("RGB", (W, H), (20, 24, 33))
g = Image.open(shot).convert("RGB")
# поле с трубами (нижняя часть скриншота) — справа, крупно, без сглаживания
board = g.crop((40, 428, 680, 1138))
board = board.resize((board.width * H // board.height, H), Image.NEAREST)
bx = W - board.width + 40
bg.paste(ImageEnhance.Brightness(board).enhance(0.9), (bx, (H - board.height) // 2))
# затемнение слева под текст
shade = Image.new("L", (W, H), 0)
d = ImageDraw.Draw(shade)
for x in range(W):
    a = 255 if x < 470 else max(0, 255 - (x - 470) * 2)
    d.line([(x, 0), (x, H)], fill=a)
bg = Image.composite(Image.new("RGB", (W, H), (20, 24, 33)), bg, shade)
icon = Image.open("assets/icons/icon_192.png").convert("RGBA").resize((144, 144), Image.NEAREST)
bg.paste(icon, (48, 60), icon)
d = ImageDraw.Draw(bg)
bold = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
reg = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
d.text((48, 232), "Pipe Pressure", font=ImageFont.truetype(bold, 64), fill=(233, 168, 98))
d.text((50, 312), "Давление · мастер по вызову", font=ImageFont.truetype(reg, 30), fill=(230, 222, 200))
d.text((50, 372), "Крути трубы. Держи напор.", font=ImageFont.truetype(reg, 26), fill=(150, 200, 230))
d.text((50, 408), "Выполняй заказы клиентов.", font=ImageFont.truetype(reg, 26), fill=(150, 200, 230))
bg.save(out)
print("feature graphic:", out, bg.size)
