#!/bin/bash
# Puts the debug build on the one phone connected, and settles what covers the game on its first launch.
set -euo pipefail
adb install -r app/build/outputs/apk/play/debug/app-play-debug.apk
adb install -r app/build/outputs/apk/androidTest/play/debug/app-play-debug-androidTest.apk
adb shell settings put global hide_error_dialogs 1
adb shell settings put secure immersive_mode_confirmations confirmed
# Lying flat: an emulator stands on its end, where balls roll by themselves and level 15 wins itself
adb emu sensor set acceleration 0:0:9.81 || true
