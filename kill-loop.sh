#!/bin/bash
# Kills the repro app at a random moment while it saves, many times over, on a booted iOS Simulator.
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

for n in $(seq 1 "$RUNS"); do
  # At launch the app records the last run, then starts saving
  pid=$(xcrun simctl launch "$UDID" "$BUNDLE" | awk '{ print $2 }')
  sleep "$(perl -e 'print 1.5 + rand(1.5)')"
  kill -9 "$pid"
  sleep 1
done

# Launch once more, without saving, to record the last kill
rm "$DIR/autostart"
xcrun simctl launch "$UDID" "$BUNDLE" > /dev/null
sleep 2
cat "$DIR/results.json"; echo
