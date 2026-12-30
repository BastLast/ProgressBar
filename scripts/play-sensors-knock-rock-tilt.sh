#!/bin/bash
# Plays the levels 38, 46, 50 and 54, after the most likely mistake of each, on a running emulator whose image
# allows `adb root`. Usage: scripts/play-sensors-knock-rock-tilt.sh [emulator-5554 ["38 54"]]
set -u
# The numbers of the levels are their ids, not those they show
. "$(dirname "$0")/level.sh"
PKG=com.bastlast.progressbar
ADB="${ANDROID_HOME:-$HOME/Library/Android/sdk}/platform-tools/adb -s ${1:-emulator-5554}"
failed=0
$ADB root > /dev/null; $ADB wait-for-device

sensor() { $ADB emu sensor set "$1" "$2" > /dev/null; }
won() { $ADB shell "run-as $PKG cat files/done 2>/dev/null" | tr ',' '\n' | grep -qx "$1"; }
# What the phone feels towards the right and the top of its screen, then towards the player: the screen is in
# landscape, so the axes of the phone are turned
turned=$($ADB shell dumpsys window displays | grep -o 'mCurrentRotation=ROTATION_[0-9]*' | head -1)
lean() {
	case $turned in
		*_270) sensor acceleration "$(minus "$2"):$1:$3" ;;
		*) sensor acceleration "$2:$(minus "$1"):$3" ;;
	esac
}
minus() { case $1 in -*) echo "${1#-}" ;; 0) echo 0 ;; *) echo "-$1" ;; esac; }
# The phone stays as the move left it: on a slow machine the game takes longer to see it
soon() { for _ in $(seq 15); do won "$1" && return; sleep 1; done; return 1; }
# Plays the mistake, which must win nothing, then the right move
play() {
	local number=$1
	$ADB shell am force-stop $PKG
	$ADB shell "run-as $PKG sh -c 'mkdir -p files; rm -f files/done files/skipped files/save'"
	lean 0 0 9.81; $ADB shell am start -n "$PKG/$(activity "$number")" > /dev/null 2>&1; sleep 2
	turned=$($ADB shell dumpsys window displays | grep -o 'mCurrentRotation=ROTATION_[0-9]*' | head -1)
	"$2"; sleep 1
	if won "$number"; then echo "level $number: won by a MISTAKE"; failed=1; return; fi
	"$3"
	if soon "$number"; then echo "level $number: won"; else echo "level $number: LOST"; failed=1; fi
}

shake() { for _ in $(seq 10); do lean 14 0 9.81; sleep 0.12; lean -14 0 9.81; sleep 0.12; done; lean 0 0 9.81; }
# The game is deaf while it knocks: three knocks right after its turn, wherever it is, need a few tries. A knock is over
# at once, faster than two calls of adb on a slow machine: it goes through one connection to the emulator.
knock() {
	for _ in $(seq 6); do
		python3 - "${ADB##*-}" <<-'PYTHON'
			import pathlib, socket, sys, time
			phone = socket.create_connection(("localhost", int(sys.argv[1])))
			def say(line): phone.sendall((line + "\n").encode())
			key = pathlib.Path.home() / ".emulator_console_auth_token"
			if key.exists(): say("auth " + key.read_text().strip())
			time.sleep(0.3)
			for _ in range(3):
			    say("sensor set acceleration 0:0:15"); time.sleep(0.03)
			    say("sensor set acceleration 0:0:9.81"); time.sleep(0.4)
			say("quit"); time.sleep(0.1)
		PYTHON
		sleep 0.9; won 38 && return
	done
}
# Along a slow wave, 13 degrees on each side
rock() {
	for _ in $(seq 5); do
		for x in 0.8 1.6 2.2 1.6 0.8 0 -0.8 -1.6 -2.2 -1.6 -0.8 0; do lean $x 0 9.6; sleep 0.18; done
	done
}
flat() { lean 0 0 9.81; sleep 3; }
upside_down() { lean 0 9 4; sleep 1; lean 0 -9 4; sleep 5.5; }
touch_ball() { $ADB shell input swipe 1700 800 300 540 600; }
# To the bottom left corner, then up along the edge where the camera is, until it is in
roll() { for _ in $(seq 6); do won 54 && return; lean 3 3 9; sleep 2.6; lean 2 -1.5 9.6; sleep 2; done; }

# All of them, or only those named after the emulator
for level in ${2:-38 46 50 54}; do
	case $level in
		38) play 38 shake knock ;;
		46) play 46 shake rock ;;
		50) play 50 flat upside_down ;;
		54) play 54 touch_ball roll ;;
	esac
done
lean 0 0 9.81
exit $failed
