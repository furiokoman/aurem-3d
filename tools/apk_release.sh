#!/usr/bin/env bash
# Veröffentlicht eine APK aus tools/apk.sh als Release "apk-latest". Installierte
# Apps laden sie von dort selbst (scripts/core/apk_update.gd).
#
#   tools/apk_release.sh <Aurem3D.apk> <Nummer>
#
# Die Nummer ist dieselbe wie bei tools/apk.sh und muss jedes Mal steigen. Der
# Stand muss gepusht sein. Braucht nur `gh api`, kein GraphQL.
set -eu
APK="$(realpath "$1")"; N="$2"
cd "$(dirname "$0")/.."
REPO="${GH_REPO:-furiokoman/aurem-3d}"
TAG=apk-latest
SHA="$(git rev-parse HEAD)"
DIR="$(mktemp -d)"
trap 'rm -rf "$DIR"' EXIT
cp "$APK" "$DIR/Aurem3D.apk"
python3 tools/version.py "$DIR" "https://github.com/$REPO/releases/download/$TAG" "$SHA" "$N"

NOTES="Neueste Android-Version (1.$N), ab Android 7.

Aurem3D.apk herunterladen und öffnen, Android fragt beim ersten Mal nach der Erlaubnis für unbekannte Apps. Danach hält sich das Spiel selbst aktuell: Es lädt neue Versionen im Hintergrund und bietet sie im Titel und im Pausemenü zum Installieren an."
ID="$(gh api "repos/$REPO/releases/tags/$TAG" --jq .id 2> /dev/null || true)"
case "$ID" in
	''|*[!0-9]*) ID="$(gh api "repos/$REPO/releases" -f tag_name="$TAG" -f target_commitish="$SHA" -f name="Aurem 3D für Android" -f body="$NOTES" -f make_latest=false --jq .id)" ;;
	*) gh api -X PATCH "repos/$REPO/releases/$ID" -f body="$NOTES" > /dev/null ;;
esac

# Erst das Spiel, dann die Nummer: Passt etwas noch nicht zusammen, merkt die
# App es an der Prüfsumme und versucht es später wieder.
for FILE in Aurem3D.apk version.json; do
	OLD="$(gh api "repos/$REPO/releases/$ID/assets?per_page=100" --jq ".[] | select(.name == \"$FILE\") | .id")"
	[ -z "$OLD" ] || gh api -X DELETE "repos/$REPO/releases/assets/$OLD"
	TYPE=application/json; [ "$FILE" = version.json ] || TYPE=application/vnd.android.package-archive
	gh api -X POST "https://uploads.github.com/repos/$REPO/releases/$ID/assets?name=$FILE" -H "Content-Type: $TYPE" --input "$DIR/$FILE" --jq '.name + " " + .state'
done
