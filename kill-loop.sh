#!/bin/bash
# Kills the repro app at a random moment while it saves, many times over, on a booted iOS Simulator.
# After each kill it checks target.txt from the Mac, and prints the count so far.
# Usage: ./kill-loop.sh [runs] [simulator udid]
set -e
RUNS=${1:-50}
UDID=${2:-booted}
BUNDLE=com.example.filesystemmoverepro

# Launch once so the app creates its folder, then ask it to start saving at every launch
xcrun simctl launch "$UDID" "$BUNDLE" > /dev/null
sleep 2
DIR="$(xcrun simctl get_app_container "$UDID" "$BUNDLE" data)/Documents/repro"
touch "$DIR/autostart"
xcrun simctl terminate "$UDID" "$BUNDLE" || true

missing=0
for n in $(seq 1 "$RUNS"); do
  # At launch the app records the last run, then starts saving
  pid=$(xcrun simctl launch "$UDID" "$BUNDLE" | awk '{ print $2 }')
  sleep "$(perl -e 'print 1.5 + rand(1.5)')"
  kill -9 "$pid"
  sleep 1
  [ -f "$DIR/target.txt" ] || missing=$((missing + 1))
  echo "run $n of $RUNS: target.txt missing $missing times"
done

# Launch once more, without saving, so the app records the last kill too
rm "$DIR/autostart"
xcrun simctl launch "$UDID" "$BUNDLE" > /dev/null
