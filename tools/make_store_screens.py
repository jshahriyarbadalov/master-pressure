"""Скриншоты Google Play с подписями (T-71) из сырых кадров tools/store_shots.sh.
    python3 tools/make_store_screens.py <папка_сырых_кадров> <store/>
Пишет store/<язык>/{phone,tablet7,tablet10}/N_имя.png — RGB без прозрачности:
телефон 1080×1920, планшет 7" 1200×1920, планшет 10" 1600×2560.
Подписи без «лучший», «№1», «скачай» — правила Google Play."""
import os
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

RAW, STORE = sys.argv[1], sys.argv[2]
FONT = "assets/fonts/NotoSans-SemiBold.ttf"
LANGS = {"ru": "ru-RU", "az": "az-AZ", "tr": "tr-TR", "en": "en-US"}
# формат: (папка, W, H, x, y внутренней области — её размер равен сырому кадру)
FORMATS = {"phone": ("phone", 1080, 1920, 90, 347), "tab7": ("tablet7", 1200, 1920, 120, 246), "tab10": ("tablet10", 1600, 2560, 160, 328)}
SHOTS = ["1_game", "2_race", "3_map", "4_shelf", "5_win", "6_ice", "7_cities"]
CAPTIONS = {
    "ru": ["Крути трубы — держи напор", "Гонка на время: кто быстрее?", "Отбей город район за районом",
           "Собери подарки на полку", "Обгони Бориса и получи премию", "Лёд, протечки и условия клиентов",
           "Выбери, с какого города начать"],
    "az": ["Boruları fırlat — təzyiqi saxla", "Vaxta qarşı yarış: kim daha sürətlidir?", "Rayonları bir-bir geri al",
           "Hədiyyələri rəfinə yığ", "Raufu ötüb keç, mükafat qazan", "Buz, sızmalar və müştəri şərtləri",
           "Hansı şəhərdən başlayacağını seç"],
    "tr": ["Boruları çevir — basıncı koru", "Zamana karşı yarış: kim daha hızlı?", "Mahalleleri birer birer geri al",
           "Hediyeleri rafında topla", "Cemal'i geç, ödülü kazan", "Buz, sızıntılar ve müşteri şartları",
           "Hangi şehirden başlayacağını seç"],
    "en": ["Turn the pipes — keep the pressure", "Race the clock: who's faster?", "Win the city back, district by district",
           "Fill your shelf with gifts", "Beat John and earn a bonus", "Ice, leaks and picky clients",
           "Choose the city you start in"],
}
BG_TOP, BG_BOT = (31, 45, 66), (13, 20, 32)
TEXT, WATER, OUTLINE, COPPER = (255, 243, 220), (63, 177, 255), (13, 20, 32), (208, 138, 72)


def background(w, h):
    bg = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(bg)
    for y in range(h):
        t = y / h
        d.line([(0, y), (w, y)], fill=tuple(int(BG_TOP[i] * (1 - t) + BG_BOT[i] * t) for i in range(3)))
    cell = w // 9  # плитки поля, едва заметные
    tile = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    td = ImageDraw.Draw(tile)
    for i in range(0, w // cell + 1):
        for j in range(0, h // cell + 1):
            if (i + j) % 2 == 0:
                td.rectangle([i * cell, j * cell, (i + 1) * cell, (j + 1) * cell], fill=(255, 255, 255, 7))
    bg.paste(tile, (0, 0), tile)
    return bg


def wrap(d, text, font, max_w):
    words, lines, cur = text.split(" "), [], ""
    for wd in words:
        t = (cur + " " + wd).strip()
        if d.textlength(t, font=font) <= max_w:
            cur = t
        else:
            lines.append(cur)
            cur = wd
    lines.append(cur)
    if len(lines) == 2:  # две строки поровну, без одинокого слова внизу
        both = [(" ".join(words[:i]), " ".join(words[i:])) for i in range(1, len(words)) if words[i] != "—"]
        lines = list(min(both, key=lambda p: max(d.textlength(x, font=font) for x in p)))
    return lines


def caption(img, text, band_h):
    w = img.width
    d = ImageDraw.Draw(img)
    size = int(w * 0.068)
    while True:
        f = ImageFont.truetype(FONT, size)
        lines = wrap(d, text, f, w * 0.86)
        lh = int(size * 1.18)
        if (len(lines) <= 2 and lh * len(lines) <= band_h * 0.72) or size < 30:
            break
        size -= 2
    y = (band_h - lh * len(lines)) // 2 - int(band_h * 0.05)
    for ln in lines:
        tw = d.textlength(ln, font=f)
        x = (w - tw) / 2
        d.text((x + 3, y + 4), ln, font=f, fill=OUTLINE)  # тень
        d.text((x, y), ln, font=f, fill=TEXT)
        y += lh
    # медная черта под подписью
    lw = int(w * 0.12)
    d.rounded_rectangle([(w - lw) // 2, y + int(lh * 0.28), (w + lw) // 2, y + int(lh * 0.28) + max(6, w // 160)], radius=4, fill=COPPER)


def frame(img, shot, x, y):
    r = int(shot.width * 0.045)
    sh = Image.new("RGBA", img.size, (0, 0, 0, 0))  # тень под кадром
    ImageDraw.Draw(sh).rounded_rectangle([x - 4, y + 14, x + shot.width + 4, y + shot.height + 24], radius=r + 6, fill=(0, 0, 0, 140))
    sh = sh.filter(ImageFilter.GaussianBlur(18))
    img.paste(sh, (0, 0), sh)
    d = ImageDraw.Draw(img)
    bw = max(6, shot.width // 110)
    d.rounded_rectangle([x - bw, y - bw, x + shot.width + bw, y + shot.height + bw], radius=r + bw, fill=OUTLINE)
    m = Image.new("L", shot.size, 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, shot.width - 1, shot.height - 1], radius=r, fill=255)
    img.paste(shot, (x, y), m)


for key, (folder, W, H, x, y) in FORMATS.items():
    for lang, loc in LANGS.items():
        out_dir = os.path.join(STORE, loc, folder)
        os.makedirs(out_dir, exist_ok=True)
        for k, name in enumerate(SHOTS):
            src = os.path.join(RAW, f"{key}_{lang}_{name}.png")
            if not os.path.exists(src):
                print("нет кадра", src)
                continue
            shot = Image.open(src).convert("RGB")
            img = background(W, H)
            caption(img, CAPTIONS[lang][k], y)
            frame(img, shot, x, y)
            img.save(os.path.join(out_dir, f"{name}.png"), optimize=False)
        print(folder, loc, "готово")
