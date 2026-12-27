#!/bin/sh
# Проверочный APK с тестовой рекламой Google (T-90). Ставится рядом с игрой, в Play не загружать.
#   sh tools/export_ads_test.sh путь_к_godot путь_к_apk
# Нужны JAVA_HOME (JDK 17+), ANDROID_HOME и шаблоны экспорта 4.7.2 с android_source.zip.
set -e
GODOT="$1"
OUT="$2"
mkdir -p "$(dirname "$OUT")"
KS="${ADS_TEST_KEYSTORE:-$HOME/.android/davlenie-ads-test.keystore}"  # один ключ — новые сборки ставятся поверх
if [ ! -f "$KS" ]; then
  mkdir -p "$(dirname "$KS")"
  "$JAVA_HOME/bin/keytool" -genkeypair -keystore "$KS" -storepass android -alias androiddebugkey \
    -keypass android -keyalg RSA -validity 10000 -dname "CN=Android Debug,O=Android,C=US" >/dev/null 2>&1
fi
export GODOT_ANDROID_KEYSTORE_DEBUG_PATH="$KS"
export GODOT_ANDROID_KEYSTORE_DEBUG_USER="androiddebugkey"
export GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD="android"
"$GODOT" --headless --editor --quit >/dev/null 2>&1 || true
ES=$(ls "$HOME"/.config/godot/editor_settings-4*.tres | head -1)
grep -v -e '^export/android/android_sdk_path' -e '^export/android/java_sdk_path' "$ES" > "$ES.tmp"
{
  cat "$ES.tmp"
  echo "export/android/android_sdk_path = \"$ANDROID_HOME\""
  echo "export/android/java_sdk_path = \"$JAVA_HOME\""
} > "$ES"
rm "$ES.tmp"
rm -rf android
"$GODOT" --headless --install-android-build-template --export-debug "Android Ads Test" "$OUT"
test -f "$OUT"
echo "APK: $OUT"
