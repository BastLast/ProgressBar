#!/bin/bash
# Runs one share of the tests on the phone connected: scripts/ci-tests.sh 0 4 is the first of four.
set -euo pipefail
cd "$(dirname "$0")/.."
shard=$1 shards=$2
scripts/ci-install.sh
# The same screen for the game, in dp, with half the pixels to draw: there is no graphics card here
adb shell wm size 720x1600; adb shell wm density 280
mkdir -p build/ci
run() { adb shell am instrument -w -r "$@" com.bastlast.progressbar.test/androidx.test.runner.AndroidJUnitRunner; }
run -e numShards "$shards" -e shardIndex "$shard" | tee build/ci/tests.txt | grep -E "^INSTRUMENTATION_STATUS: (class|test)=|stack=|^Time|^OK|^FAILURES|^Tests run" | awk '!seen[$0]++' || true
if grep -qE "^OK \([0-9]+ tests?\)" build/ci/tests.txt; then exit 0; fi
adb logcat -d > build/ci/logcat.txt
adb exec-out screencap -p > build/ci/screen.png || true
grep -B2 -A12 -E "stack=|crashed" build/ci/tests.txt | head -150
exit 1
