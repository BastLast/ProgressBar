#!/bin/bash
# Signs the game without Google, and checks that the key is the one the README tells players to expect.
#
#   PASSWORD=... scripts/sign-foss.sh UNSIGNED.apk KEYSTORE SIGNED.apk
set -euo pipefail
readme="$(dirname "$0")/../README.md"
signer=$(find "$ANDROID_HOME/build-tools" -name apksigner | sort -V | tail -1)
"$signer" sign --ks "$2" --ks-key-alias foss --ks-pass env:PASSWORD --out "$3" "$1"
print=$("$signer" verify --print-certs "$3" | sed -n 's/.*certificate SHA-256 digest: //p' | head -1)
if [ -z "$print" ] || ! grep -qi "$print" <<< "$(tr -d ':' < "$readme")"; then
	echo "error: signed by $print, which the README does not know"; exit 1
fi
echo "$3: signed by $print"
