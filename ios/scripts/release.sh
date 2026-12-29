#!/bin/bash
# Builds and signs the game for the App Store, from CERTIFICATE (a .p12, in base64), CERTIFICATE_PASSWORD and
# PROFILE (in base64), into the folder given: ios/scripts/release.sh /tmp/release
set -euo pipefail
cd "$(dirname "$0")/.."
out=$1; mkdir -p "$out"
work=$(mktemp -d) keychain=$work/release.keychain-db password=$(uuidgen)
before=$(security list-keychains -d user | xargs)
# shellcheck disable=SC2086
trap 'security list-keychains -d user -s $before; security delete-keychain "$keychain" 2>/dev/null; rm -rf "$work"' EXIT

security create-keychain -p "$password" "$keychain"
security set-keychain-settings -lut 3600 "$keychain"
security unlock-keychain -p "$password" "$keychain"
base64 -d <<< "$CERTIFICATE" > "$work/certificate.p12"
security import "$work/certificate.p12" -k "$keychain" -P "$CERTIFICATE_PASSWORD" -T /usr/bin/codesign > /dev/null
security set-key-partition-list -S apple-tool:,apple: -s -k "$password" "$keychain" > /dev/null
# shellcheck disable=SC2086
security list-keychains -d user -s "$keychain" $before

base64 -d <<< "$PROFILE" > "$work/profile.mobileprovision"
security cms -D -i "$work/profile.mobileprovision" > "$work/profile.plist"
id=$(plutil -extract UUID raw "$work/profile.plist") name=$(plutil -extract Name raw "$work/profile.plist") team=$(plutil -extract TeamIdentifier.0 raw "$work/profile.plist")
profiles=~/Library/Developer/Xcode/UserData/Provisioning\ Profiles
mkdir -p "$profiles" && cp "$work/profile.mobileprovision" "$profiles/$id.mobileprovision"

xcodebuild archive -project ProgressBar.xcodeproj -scheme ProgressBar -configuration Release -destination generic/platform=iOS \
	-archivePath "$work/ProgressBar.xcarchive" -quiet \
	CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY="Apple Distribution" DEVELOPMENT_TEAM="$team" PROVISIONING_PROFILE_SPECIFIER="$name"
plutil -create xml1 "$work/export.plist"
plutil -insert method -string app-store-connect "$work/export.plist"
plutil -insert signingStyle -string manual "$work/export.plist"
plutil -insert teamID -string "$team" "$work/export.plist"
plutil -insert provisioningProfiles -json "{\"com.bastlast.progressbar\": \"$name\"}" "$work/export.plist"
xcodebuild -exportArchive -archivePath "$work/ProgressBar.xcarchive" -exportOptionsPlist "$work/export.plist" -exportPath "$work/export" -quiet

mv "$work/export/"*.ipa "$out/ProgressBar.ipa"
(cd "$work/ProgressBar.xcarchive/dSYMs" && zip -qr "$out/ProgressBar.dSYM.zip" .)
unzip -qo "$out/ProgressBar.ipa" -d "$work/check"
codesign --verify --deep --strict "$work/check/Payload/"*.app
echo "$out/ProgressBar.ipa: $(plutil -extract CFBundleShortVersionString raw "$work/check/Payload/"*.app/Info.plist) ($(plutil -extract CFBundleVersion raw "$work/check/Payload/"*.app/Info.plist))"
