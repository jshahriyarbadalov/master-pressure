#!/bin/sh
# Собирает bin/PipeAds.aar из исходника рядом. Нужны JDK 17+, ANDROID_HOME (platforms;android-36)
# и шаблоны экспорта Godot 4.7.2 (из них берётся godot-lib). Gradle не нужен.
#   sh addons/pipe_ads/src/build.sh
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
TPL="${GODOT_TEMPLATES:-$HOME/.local/share/godot/export_templates/4.7.2.stable}/android_source.zip"
JAR="$ANDROID_HOME/platforms/android-36/android.jar"
[ -f "$TPL" ] && [ -f "$JAR" ] || { echo "Нет $TPL или $JAR"; exit 1; }
W="$(mktemp -d)"
trap 'rm -rf "$W"' EXIT
G=https://dl.google.com/android/maven2
aar() { # путь имя версия → classes.jar
  curl -sSfL -o "$W/$2.aar" "$G/$1/$2/$3/$2-$3.aar"
  unzip -qo "$W/$2.aar" classes.jar -d "$W/$2" && CP="$CP:$W/$2/classes.jar"
}
CP="$JAR"
# версии — те же, что в export_plugin.gd
aar com/google/android/gms play-services-ads 25.6.0
aar com/google/android/gms play-services-ads-api 25.6.0
aar com/google/android/gms play-services-basement 18.9.0
aar com/google/android/ump user-messaging-platform 4.0.0
curl -sSfL -o "$W/annotation.jar" "$G/androidx/annotation/annotation-jvm/1.9.1/annotation-jvm-1.9.1.jar"
unzip -qo -j "$TPL" 'libs/release/godot-lib.template_release.aar' -d "$W"
unzip -qo "$W/godot-lib.template_release.aar" classes.jar -d "$W/godot"
CP="$CP:$W/annotation.jar:$W/godot/classes.jar"
mkdir "$W/cls" "$W/out"
javac -nowarn --release 17 -encoding UTF-8 -cp "$CP" -d "$W/cls" "$HERE"/com/activedream/pipeads/*.java
(cd "$W/cls" && find . -name '*.class' -exec touch -t 202612270000 {} + && find . -name '*.class' | sort | zip -qX "$W/out/classes.jar" -@)
cp "$HERE/AndroidManifest.xml" "$HERE/proguard.txt" "$W/out/"
: > "$W/out/R.txt"
(cd "$W/out" && touch -t 202612270000 * && rm -f "$HERE/../bin/PipeAds.aar" && zip -qX "$HERE/../bin/PipeAds.aar" AndroidManifest.xml R.txt classes.jar proguard.txt)
ls -la "$HERE/../bin/PipeAds.aar"
