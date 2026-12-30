"""Склеить части gen_race_pack.gd в levels/race.json: python3 tools/join_race_pack.py часть1.json часть2.json …"""
import json
import sys

out = {}
for p in sys.argv[1:]:
    with open(p, encoding="utf-8") as f:
        out.update(json.load(f))
with open("levels/race.json", "w", encoding="utf-8") as f:
    json.dump({"levels": dict(sorted(out.items()))}, f, ensure_ascii=False, separators=(",", ":"))
    f.write("\n")
print(len(out), "полей")
