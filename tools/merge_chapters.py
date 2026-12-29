"""Склейка глав 8–10 (T-70) в levels/packs/proto.json + кривая сложности внутри главы.

    python3 tools/merge_chapters.py /tmp/ch8.json /tmp/ch9.json /tmp/ch10.json

Город Мирового тура (1.0.13) — глава N после Баку, по возрастанию сложности, босс последний;
заказы до неё не трогаются, повторный запуск заменяет только эту главу:
    python3 tools/merge_chapters.py --city 11 /tmp/ch11.json

Первые 70 заказов не трогаются; позиции 71–100 заменяются (повторный запуск — то же самое).
Формат как у JsonIo.write в Godot: отступ в один пробел.

Кривая (решение владельца 15.12): после 60-го поле уже максимальное, поэтому
разнообразие — порядком заказов внутри главы, босс всегда последний:
  8 — по возрастанию (начало легче конца 7-й, потом рост),
  9 — волна (подъём, спад, подъём),
  10 — случайный порядок (детерминированный, seed 100).
"""
import json
import random
import sys

WAVE = [2, 4, 6, 0, 3, 5, 7, 1, 8]  # индексы в отсортированных по сложности 9 заказах


def score(d):
    return float(d["meta"]["difficulty"]["score"]) * (1.0 + 0.1 * len(d["meta"].get("ice", [])))


def shape(ch_no, levels):
    normal, boss = levels[:9], levels[9:]
    srt = sorted(normal, key=score)
    if ch_no >= 12:  # первый заказ города — знакомство с деталью, остальные по возрастанию
        normal = normal[:1] + sorted(normal[1:], key=score)
    elif ch_no == 8 or ch_no == 11:
        normal = srt
    elif ch_no == 9:
        normal = [srt[k] for k in WAVE]
    elif ch_no == 10:
        normal = list(normal)
        random.Random(100).shuffle(normal)
    # босс платит не меньше двух оплат самого дорогого заказа главы (после перестановки)
    for b in boss:
        b["order"]["pay"] = max(int(b["order"]["pay"]), 2 * max(int(d["order"]["pay"]) for d in normal))
    first = (ch_no - 1) * 10
    for k, d in enumerate(normal + boss):
        d["meta"]["campaign_slot"] = first + k + 1
    return normal + boss

PACK = "levels/packs/proto.json"
KEEP = 70

pack = json.load(open(PACK, encoding="utf-8"))
if sys.argv[1] == "--city":
    city_ch = int(sys.argv[2])
    keep = (city_ch - 1) * 10
    levels = pack["levels"][:keep]
    assert len(levels) == keep, f"в паке {len(levels)} заказов, нужно {keep}"
    ch = json.load(open(sys.argv[3], encoding="utf-8"))
    assert len(ch) == 10, sys.argv[3]
    ch = shape(city_ch, ch)
    print(sys.argv[3], " ".join("%.1f" % score(d) for d in ch))
    levels += ch
    inputs = []
else:
    levels = pack["levels"][:KEEP]
    assert len(levels) == KEEP, f"в паке {len(levels)} заказов, нужно {KEEP}"
    inputs = sys.argv[1:]
for n, path in enumerate(inputs):
    ch = json.load(open(path, encoding="utf-8"))
    assert len(ch) == 10, path
    ch = shape(8 + n, ch)
    print(path, " ".join("%.1f" % score(d) for d in ch))
    levels += ch
pack["levels"] = levels
with open(PACK, "w", encoding="utf-8") as f:
    f.write(json.dumps(pack, ensure_ascii=False, indent=" "))
print(len(levels), "заказов")
