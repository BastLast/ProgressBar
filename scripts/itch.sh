#!/bin/bash
# Puts both games on itch.io, each in the place of its version before. butler, the tool of itch.io, needs BUTLER_API_KEY.
#
#   scripts/itch.sh hello                       only checks that itch.io lets us in
#   scripts/itch.sh send 2.4.3 PLAY.apk FOSS.apk
set -euo pipefail
page=bastlast/progressbar
if [ -z "${BUTLER_API_KEY:-}" ]; then
	echo "::warning title=itch.io::no BUTLER_API_KEY in the environment google-play: nothing was sent to itch.io"; exit 0
fi
butler=$(command -v butler || true)
if [ -z "$butler" ]; then
	# This version and no other: it holds the key
	work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
	curl -fsSL --retry 3 -o "$work/butler.zip" https://broth.itch.zone/butler/linux-amd64/15.32.0/archive/default
	echo "2335971394ef6596f95ded0833e85ee28755e13761716ef4c91d6b11f69162f5  $work/butler.zip" | sha256sum -c -
	unzip -q "$work/butler.zip" -d "$work"
	butler=$work/butler; chmod +x "$butler"
fi
case "${1:-}:$#" in
	hello:1) "$butler" status "$page" ;;
	send:4)
		"$butler" push --userversion "$2" "$3" "$page:android-play"
		"$butler" push --userversion "$2" "$4" "$page:android-foss" ;;
	*) sed -n '2,5s/^# \{0,1\}//p' "$0"; exit 1 ;;
esac
