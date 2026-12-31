#!/usr/bin/env bash
# Baut die Browser-Version. Sie entsteht in einer Kopie, weil die Oberflächen
# dafür kleiner gerechnet werden: weniger zu laden, weniger Speicher am Handy.
#
#   tools/web.sh <godot> <Zielordner> [Nummer]
set -eu
GODOT="$1"; OUT="$(realpath -m "$2")"; N="${3:-0}"
cd "$(dirname "$0")/.."
SHA="$(git rev-parse HEAD)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
git ls-files -z --cached --others --exclude-standard | tar --null --files-from=- --ignore-failed-read -c | tar -x -C "$TMP"
mkdir -p "$OUT"
cd "$TMP"
printf 'extends RefCounted\nconst SHA := "%s"\nconst BUILD := %s\nconst VERSION := "1.%s"\n' "$SHA" "$N" "$N" > build_info.gd
"$GODOT" --headless --script res://tools/web_small.gd > /dev/null 2>&1
"$GODOT" --headless --import > /dev/null 2>&1
"$GODOT" --headless --export-release Web "$OUT/index.html" > export.log 2>&1 || { tail -40 export.log; exit 1; }
test -s "$OUT/index.wasm" && test -s "$OUT/index.pck"
cp docs/bild.jpg "$OUT/vorschau.jpg"
printf '{"sha": "%s", "build": %s}\n' "$SHA" "$N" > "$OUT/version.json"
