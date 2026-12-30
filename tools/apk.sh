#!/usr/bin/env bash
# Baut die APK. Braucht das Android-SDK (build-tools 36.1.0, platform 36), Java 17
# und den Schlüssel: Nur mit demselben Schlüssel lässt sich eine neue APK über
# die alte installieren.
#
#   tools/apk.sh <godot> <Ziel.apk> <Nummer>
#
# Umgebung: GODOT_ANDROID_KEYSTORE_RELEASE_PATH, _USER, _PASSWORD
set -eu
GODOT="$1"; OUT="$(realpath -m "$2")"; N="$3"
cd "$(dirname "$0")/.."
mkdir -p "$(dirname "$OUT")"
cp export_presets.cfg /tmp/presets.$$
trap 'mv /tmp/presets.$$ export_presets.cfg; rm -f build_info.gd build_info.gd.uid' EXIT
sed -i "s/^version\/code=.*/version\/code=$N/; s/^version\/name=.*/version\/name=\"1.$N\"/" export_presets.cfg
printf 'extends RefCounted\nconst SHA := "%s"\nconst BUILD := %s\nconst VERSION := "1.%s"\n' "$(git rev-parse HEAD)" "$N" "$N" > build_info.gd
"$GODOT" --headless --import > /dev/null 2>&1
"$GODOT" --headless --export-release Android "$OUT"
test -s "$OUT"
