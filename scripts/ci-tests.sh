#!/bin/bash
# Runs one share of the tests on the phone connected: scripts/ci-tests.sh 0 4 is the first of four.
# On a slow machine, a gesture or two may be lost on the way: up to three tests that fail are played again, twice at
# most, and said to be. Beyond that something is broken.
set -euo pipefail
cd "$(dirname "$0")/.."
shard=$1 shards=$2 out=build/ci
scripts/ci-install.sh
# The same screen for the game, in dp, with half the pixels to draw: there is no graphics card here
adb shell wm size 720x1600; adb shell wm density 280
mkdir -p $out

# Runs tests into a file, showing what matters of it
run() {
	local file=$1; shift
	adb shell am instrument -w -r "$@" com.bastlast.progressbar.test/androidx.test.runner.AndroidJUnitRunner > "$file"
	grep -E "^INSTRUMENTATION_STATUS: stack=|^Time|^OK|^Tests run|crashed" "$file" || true
}
passed() { grep -qE "^OK \([0-9]+ tests?\)" "$1"; }
# The tests that failed, as class#method
lost() { python3 - "$1" <<'PYTHON'
import re, sys
lost, one = [], {}
for line in open(sys.argv[1], errors="replace"):
    if found := re.match(r"INSTRUMENTATION_STATUS: (class|test)=(.*)", line): one[found[1]] = found[2].strip()
    elif re.match(r"INSTRUMENTATION_STATUS_CODE: -[12]", line): lost.append(f"{one['class']}#{one['test']}")
print(",".join(lost))
PYTHON
}

# What a machine this slow cannot judge, see HardPlayer: said, and left to a faster one
slow() { adb logcat -d -s TooSlowToJudge:W | sed -n 's/.*TooSlowToJudge: /::warning title=Too slow to judge::/p' || true; }
trap slow EXIT

adb logcat -G 4M || true
run $out/tests.txt -e numShards "$shards" -e shardIndex "$shard"
passed $out/tests.txt && exit 0
adb logcat -d > $out/logcat.txt
adb exec-out screencap -p > $out/screen.png || true
grep -A12 -E "stack=|crashed" $out/tests.txt | head -150

again=$(lost $out/tests.txt)
# A crash stops all the tests: it is no lost gesture
if grep -q "crashed" $out/tests.txt || [ -z "$again" ] || [ "$(tr ',' '\n' <<< "$again" | wc -l)" -gt 3 ]; then exit 1; fi
for turn in 1 2; do
	echo "::warning title=Played again::$again"
	run "$out/again-$turn.txt" -e class "$again"
	passed "$out/again-$turn.txt" && exit 0
	again=$(lost "$out/again-$turn.txt")
	[ -n "$again" ] || exit 1
done
exit 1
