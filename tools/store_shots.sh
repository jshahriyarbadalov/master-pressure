#!/bin/sh
# Сырые кадры для скриншотов Google Play (T-109): 7 экранов × 4 языка × 3 формата.
#   sh tools/store_shots.sh <папка> [phone|tab7|tab10]   (часть языков: LANGS="tr" sh …; другой Godot: GODOT=путь)
# Внутренняя область кадра — одинаковое соотношение ~0.595 (логически 720×1210), разное разрешение:
#   phone 900×1513 (в кадре 1080×1920), tab7 960×1614 (1200×1920), tab10 1280×2152 (1600×2560).
# Что на кадрах — tools/store_shots.gd. Подписи и рамку добавляет tools/make_store_screens.py.
set -e
OUT=$1
ONLY=${2:-}
mkdir -p "$OUT"
for spec in "phone 900 1513" "tab7 960 1614" "tab10 1280 2152"; do
	set -- $spec
	[ -n "$ONLY" ] && [ "$ONLY" != "$1" ] && continue
	for l in ${LANGS:-ru az tr en}; do
		xvfb-run -a -s "-screen 0 ${2}x$(($3 + 40))x24" "${GODOT:-godot}" --rendering-driver opengl3 --resolution ${2}x${3} \
			-s tools/store_shots.gd -- $l "$OUT/${1}_${l}" 2>&1 | grep -iE "script error" -A4 || true
	done
done
