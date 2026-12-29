#!/bin/bash
# Plays the levels that need the sensors or the plug, on a running emulator whose image allows `adb root`.
# Usage: scripts/play-sensors.sh [emulator-5554]
set -u
PKG=com.bastlast.progressbar
ADB="${ANDROID_HOME:-$HOME/Library/Android/sdk}/platform-tools/adb -s ${1:-emulator-5554}"
failed=0
$ADB root > /dev/null; $ADB wait-for-device

sensor() { $ADB emu sensor set "$1" "$2" > /dev/null; }
rest() { sensor acceleration 0:0:9.81; sensor gyroscope 0:0:0; sensor magnetic-field 0:30:-40; sensor light 100; sensor proximity 1; $ADB emu power ac off > /dev/null; }
won() { $ADB shell "run-as $PKG cat files/done 2>/dev/null" | tr ',' '\n' | grep -qx "$1"; }
# The phone stays as the move left it: on a slow machine the game takes longer to see it
soon() { for _ in $(seq 15); do won "$1" && return; sleep 1; done; return 1; }
play() {
	local number=$1; shift
	$ADB shell am force-stop $PKG
	$ADB shell "run-as $PKG sh -c 'mkdir -p files; rm -f files/done files/skipped files/save'"
	rest; $ADB shell am start -n "$PKG/.levels.Level$number" > /dev/null 2>&1; sleep 2
	"$@"
	if soon "$number"; then echo "level $number: won"; else echo "level $number: LOST"; failed=1; fi
}
dark() { sensor light 0; }
tilt() { sensor acceleration 0:9.7:1; }
plug() { $ADB emu power ac on > /dev/null; sleep 3; $ADB emu power ac off > /dev/null; }
shake() { for _ in $(seq 12); do sensor acceleration 25:0:9.81; sleep 0.13; sensor acceleration -25:0:9.81; sleep 0.13; done; }
wave() { for _ in 1 2 3 4 5; do sensor proximity 0; sleep 0.3; sensor proximity 1; sleep 0.3; done; }
# Facing east first: the top of a landscape screen is one long side of the phone
compass() { for field in 30:0:-40 0:30:-40 -30:0:-40 0:-30:-40; do sensor magnetic-field $field; sleep 3; won 23 && return; done; }
spin() { sensor gyroscope 0:0:-3.2; sleep 2.6; sensor gyroscope 0:0:0; }
face_down() { sensor acceleration 0:0:-9.81; sleep 3; }
flat() { sensor acceleration 2:2:9; sleep 1; sensor acceleration 0:0:9.81; sleep 4; }
throws() { for _ in 1 2 3; do sensor acceleration 0:0:0; sleep 0.25; sensor acceleration 0:0:9.81; sleep 0.5; done; }

play 6 dark
play 11 tilt
play 14 plug
play 18 shake
play 21 wave
play 23 compass
play 25 spin
play 27 face_down
play 28 flat
play 36 throws
rest
exit $failed
