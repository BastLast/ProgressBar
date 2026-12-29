#!/bin/bash
# Plays every level won with the sensors on the phone connected, which has to be an emulator that allows `adb root`.
set -uo pipefail
cd "$(dirname "$0")/.."
scripts/ci-install.sh
phone=$(adb get-serialno); failed=0
for script in scripts/play-sensors*.sh; do
	echo "== $script"
	"$script" "$phone" && continue
	# The emulator now and then feels a move too late: all of this script once more
	echo "::warning title=Played again::$script"
	"$script" "$phone" || failed=1
done
exit $failed
