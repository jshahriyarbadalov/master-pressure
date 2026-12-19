#!/bin/sh
# Сырые кадры для скриншотов Google Play (T-71): 6 экранов × 3 языка × 3 формата.
#   sh tools/store_shots.sh <папка> [phone|tab7|tab10]   (только часть языков: LANGS="tr" sh …)
# Внутренняя область кадра — одинаковое соотношение ~0.595 (логически 720×1210), разное разрешение:
#   phone 900×1513 (в кадре 1080×1920), tab7 960×1614 (1200×1920), tab10 1280×2152 (1600×2560).
# Подписи и рамку добавляет tools/make_store_screens.py.
set -e
OUT=$1
ONLY=${2:-}
mkdir -p "$OUT"
last() { # из серии кадров оставить последний: имя_NNN.png → имя.png
	lb=$1
	lf=$(ls "$lb"_[0-9][0-9][0-9].png | sort | tail -1)
	mv "$lf" "$lb.png"
	rm -f "$lb"_[0-9][0-9][0-9].png
}
shot() { # формат W H язык имя аргументы…
	f=$1; w=$2; h=$3; l=$4; n=$5; shift 5
	xvfb-run -a -s "-screen 0 ${w}x$((h + 40))x24" godot --rendering-driver opengl3 --resolution ${w}x${h} \
		-s tools/screenshot.gd -- --out "$OUT/${f}_${l}_${n}.png" --lang $l --winter off "$@" 2>&1 | grep -iE "script error" || true
}
for spec in "phone 900 1513" "tab7 960 1614" "tab10 1280 2152"; do
	set -- $spec
	f=$1; w=$2; h=$3
	[ -n "$ONLY" ] && [ "$ONLY" != "$f" ] && continue
	for l in ${LANGS:-ru az tr en}; do
		shot $f $w $h $l 1_game --level 34 --solve 19 --done 34 --money 340 --frames 2 --every 40
		last "$OUT/${f}_${l}_1_game"
		shot $f $w $h $l 2_orders --menu orders --done 15 --chapter 1 --money 340
		shot $f $w $h $l 3_ice --level 63 --done 63 --money 340
		shot $f $w $h $l 4_win --level 12 --win 1 --done 12 --money 340 --frames 2 --every 130
		last "$OUT/${f}_${l}_4_win"
		shot $f $w $h $l 5_home --menu home --done 23 --money 340
		shot $f $w $h $l 6_shop --menu shop --money 640
	done
done
