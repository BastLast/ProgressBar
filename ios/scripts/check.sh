#!/bin/sh
# Builds the version of the App Store, unsigned, to see that it still can be: ios/scripts/check.sh
set -e
cd "$(dirname "$0")/.."
xcodebuild -project ProgressBar.xcodeproj -scheme ProgressBar -configuration Release -destination 'generic/platform=iOS' \
    -derivedDataPath build CODE_SIGNING_ALLOWED=NO build | grep -E 'error:|warning:|BUILD'
