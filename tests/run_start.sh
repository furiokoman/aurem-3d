#!/usr/bin/env bash
# Prüft das Startskript für Linux und das Steam Deck (tools/linux): Es muss vor
# dem Start den neuen Build holen, und ohne Verbindung den alten starten.
#
#   tests/run_start.sh <altes Spiel> <Ordner mit den neuen Zips> <Commit> <Build-Nummer>
set -u
OLD="$1"; ZIPS="$2"; SHA="$3"; BUILD="$4"
cd "$(dirname "$0")/.."
PORT=8766
URL="http://127.0.0.1:$PORT"
DIR="$(mktemp -d)"
export XDG_DATA_HOME="$DIR/data"; mkdir -p "$XDG_DATA_HOME"
cp "$OLD" "$DIR/Aurem3D.x86_64"
cp tools/linux/aurem3d-start.sh "$DIR"

start() { AUREM_LAUNCHER_URL="$URL/version.json" timeout 120 "$DIR/aurem3d-start.sh" --headless --quit-after 100; }

start | grep -q "Build 0" || { echo "Ohne Verbindung startet das Spiel nicht."; exit 1; }

python3 tools/version.py "$ZIPS" "$URL" "$SHA" "$BUILD" || exit 1
python3 -m http.server "$PORT" --bind 127.0.0.1 --directory "$ZIPS" > /dev/null 2>&1 &
SERVER=$!
trap 'kill $SERVER; rm -f "$ZIPS/version.json"; rm -rf "$DIR"' EXIT
sleep 2
start | grep -q "Build $BUILD" || { echo "Das Startskript hat den neuen Build nicht geholt."; cat "$DIR/update.log"; exit 1; }
echo "Das Startskript funktioniert."
