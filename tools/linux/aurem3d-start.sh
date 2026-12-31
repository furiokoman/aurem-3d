#!/usr/bin/env bash
# Startet Aurem 3D und holt vorher eine neuere Version, falls es eine gibt.
# Nötig zusätzlich zum Selbst-Update im Spiel (scripts/core/self_update.gd): Das
# tauscht die Datei erst beim normalen Beenden, nicht wenn Steam das Spiel abbricht.
# Ohne Internet oder bei jedem Fehler startet einfach die vorhandene Version.
DIR="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
FILE="Aurem3D.x86_64"
GAME="$DIR/$FILE"
URL="${AUREM_LAUNCHER_URL:-https://github.com/furiokoman/aurem-3d/releases/download/pc-latest/version.json}"
LOG="$DIR/update.log"

log() { echo "$(date '+%F %T') $*" >> "$LOG"; }
# Steams eigene Bibliotheken würden die Systemprogramme stören.
sys() { env -u LD_LIBRARY_PATH -u LD_PRELOAD "$@"; }
sha() { sys sha256sum "$1" 2>/dev/null | cut -d' ' -f1; }

update() {
	local info url zip_sha file_sha tmp
	info="$(sys curl -fsSL --connect-timeout 4 --max-time 8 "$URL")" || { log "Keine Verbindung, starte vorhandene Version"; return; }
	read -r url zip_sha file_sha < <(sys python3 -I -c '
import json,sys
e=json.loads(sys.argv[1])["linux"]; print(e["url"], e["sha256"], e["file_sha256"])' "$info" 2>/dev/null)
	[ -n "$file_sha" ] || { log "Noch keine Linux-Version veröffentlicht"; return; }
	[ "$(sha "$GAME")" = "$file_sha" ] && return
	# Schon vom Spiel selbst geladen, aber nicht mehr eingesetzt?
	if [ "$(sha "$GAME.new")" != "$file_sha" ]; then
		tmp="$(mktemp -d "$DIR/.update.XXXXXX")" || return
		if sys curl -fsSL --connect-timeout 4 --max-time 90 -o "$tmp/a.zip" "$url" \
			&& [ "$(sha "$tmp/a.zip")" = "$zip_sha" ] \
			&& sys unzip -qo "$tmp/a.zip" "$FILE" -d "$tmp" \
			&& [ "$(sha "$tmp/$FILE")" = "$file_sha" ]; then
			mv -f "$tmp/$FILE" "$GAME.new"
		fi
		rm -rf "$tmp"
	fi
	if [ "$(sha "$GAME.new")" = "$file_sha" ]; then
		chmod +x "$GAME.new" && mv -f "$GAME.new" "$GAME" && log "Aktualisiert auf ${file_sha:0:12}"
	else
		log "Update fehlgeschlagen, starte vorhandene Version"
	fi
}

update
cd "$DIR" && exec "$GAME" "$@"
