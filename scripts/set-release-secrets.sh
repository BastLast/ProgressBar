#!/bin/bash
# Gives GitHub what it needs to sign, from the files of this computer, without showing any of it.
# To run once, by the owner of the keys, and again when one of them changes:
#
#   scripts/set-release-secrets.sh android KEYSTORE            (passwords read from ~/.gradle/gradle.properties)
#   scripts/set-release-secrets.sh foss KEYSTORE PASSWORD_FILE
#   scripts/set-release-secrets.sh iphone KEY.key CERTIFICATE.cer PROFILE.mobileprovision AuthKey_XXXX.p8 ISSUER
set -euo pipefail
cd "$(dirname "$0")/.."
secret() { gh secret set "$2" --env "$1"; }
property() { sed -n "s/^PROGRESSBAR_UPLOAD_$1 *= *//p" ~/.gradle/gradle.properties | tr -d '\n'; }
case ${1:-} in
	android)
		base64 < "$2" | secret google-play ANDROID_UPLOAD_KEYSTORE
		for name in STORE_PASSWORD KEY_ALIAS KEY_PASSWORD; do property $name | secret google-play "ANDROID_UPLOAD_$name"; done ;;
	foss)
		base64 < "$2" | secret google-play ANDROID_FOSS_KEYSTORE
		tr -d '\n' < "$3" | secret google-play ANDROID_FOSS_PASSWORD ;;
	iphone)
		work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
		openssl rand -hex 24 | tr -d '\n' > "$work/password"
		openssl x509 -inform der -in "$3" -out "$work/certificate.pem"
		# The old encryption: the keychain of macOS reads no other
		/usr/bin/openssl pkcs12 -export -inkey "$2" -in "$work/certificate.pem" -out "$work/certificate.p12" -passout "file:$work/password"
		base64 < "$work/certificate.p12" | secret app-store IOS_CERTIFICATE
		secret app-store IOS_CERTIFICATE_PASSWORD < "$work/password"
		base64 < "$4" | secret app-store IOS_PROFILE
		secret app-store APP_STORE_KEY < "$5"
		basename "$5" .p8 | sed 's/AuthKey_//' | tr -d '\n' | secret app-store APP_STORE_KEY_ID
		printf '%s' "$6" | secret app-store APP_STORE_ISSUER ;;
	*) sed -n '2,8s/^# \{0,1\}//p' "$0"; exit 1 ;;
esac
