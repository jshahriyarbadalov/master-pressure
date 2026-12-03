#!/bin/sh
# Вертикальные ролики 1080×1920 для Shorts/Reels/TikTok (T-37).
#   sh tools/make_videos.sh путь_к_godot папка_вывода
# Нужны xvfb-run и ffmpeg. Каждый ролик: заказ → решение → «ВЫПОЛНЕНО» → заставка.
set -e
GODOT="$1"
OUT="${2:-/tmp/videos}"
mkdir -p "$OUT"
# язык:уровень (номера заказов с условием клиента и заметной сетью)
for job in ru:8 ru:21 az:8 az:21 en:8 en:21; do
  L=${job%%:*}; N=${job#*:}
  AVI="$OUT/raw_${L}_${N}.avi"
  xvfb-run -a -s "-screen 0 720x1280x24" "$GODOT" --rendering-driver opengl3 --fixed-fps 30 \
    --write-movie "$AVI" -s tools/video.gd -- --level "$N" --lang "$L" >/dev/null 2>&1
  ffmpeg -v error -y -i "$AVI" -vf "scale=1080:1920:flags=lanczos,format=yuv420p" \
    -c:v libx264 -preset veryfast -crf 20 -c:a aac -b:a 128k -movflags +faststart \
    "$OUT/pipe-pressure_${L}_order$((N + 1)).mp4"
  rm -f "$AVI"
  echo "$OUT/pipe-pressure_${L}_order$((N + 1)).mp4"
done
