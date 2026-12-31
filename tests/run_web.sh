#!/usr/bin/env bash
# Startet die Browser-Version ohne Fenster in Chrome und wartet, bis das Spiel
# seine Build-Nummer meldet. Danach darf eine Weile kein Fehler kommen.
#
#   tests/run_web.sh <Ordner mit index.html> [Chrome]
set -u
DIR="$1"; CHROME="${2:-google-chrome}"
TMP="$(mktemp -d)"
python3 -m http.server 8124 --bind 127.0.0.1 --directory "$DIR" > /dev/null 2>&1 &
WEB=$!
"$CHROME" --headless=new --no-sandbox --enable-unsafe-swiftshader --user-data-dir="$TMP/profile" --window-size=640,360 \
	--enable-logging=stderr --v=0 --remote-debugging-port=0 http://127.0.0.1:8124/ > "$TMP/log" 2>&1 &
BROWSER=$!
for _ in $(seq 90); do
	grep -q "Aurem 3D, Build" "$TMP/log" && break
	sleep 1
done
sleep 10
kill "$BROWSER" "$WEB" 2> /dev/null
wait 2> /dev/null
grep "CONSOLE" "$TMP/log" | grep -v "GL Driver" | cut -c1-300
if ! grep -q "Aurem 3D, Build" "$TMP/log"; then echo "Das Spiel ist nicht gestartet"; exit 1; fi
if grep "CONSOLE" "$TMP/log" | grep -E "SCRIPT ERROR|ERROR:|Uncaught"; then exit 1; fi
echo "Das Spiel läuft im Browser."
