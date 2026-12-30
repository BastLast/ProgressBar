#!/bin/bash
# Checks that the game built for F-Droid holds nothing of Google Play: its libraries, its code, its manifest, its texts.
set -euo pipefail
cd "$(dirname "$0")/.."
apk=app/build/outputs/apk/fdroid/release/app-fdroid-release-unsigned.apk
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
unzip -p "$apk" > "$work/apk.bin"
./gradlew -q :app:dependencies --configuration fdroidReleaseRuntimeClasspath > "$work/libraries.txt"
grep -q 'androidx.appcompat' "$work/libraries.txt"
cp app/build/intermediates/packaged_manifests/fdroidRelease/*/AndroidManifest.xml "$work/manifest.xml"
# The identifiers of the Play Console start with "Cgk"; the texts of resources.arsc are in UTF-8
if grep -raoE 'com[./]google[./](android[./](gms|play|finsky)|firebase)|play\.google\.com|market://|Google Play|CgkI[0-9A-Za-z]{8,}' "$work" | sort | uniq -c | grep .; then
	echo "error: the game of F-Droid holds something of Google"; exit 1
fi
if grep -oE 'uses-permission[^>]*android.permission.[A-Z_]+' "$work/manifest.xml" | grep -v 'VIBRATE$'; then
	echo "error: a permission more than the vibrations"; exit 1
fi
echo "nothing of Google in $(du -k "$apk" | cut -f1) KB"
