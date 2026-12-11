#!/bin/bash
# Kills move-kill-test at a random moment, many times over, and counts how often target.txt is missing.
# Usage: ./run.sh [expo|rename] [runs]
set -e
MODE=${1:-expo}
RUNS=${2:-100}
cd "$(dirname "$0")"
xcrun swiftc -O move-kill-test.swift -o move-kill-test

missing=0
for n in $(seq 1 "$RUNS"); do
  rm -rf work && mkdir work && echo start > work/target.txt
  ./move-kill-test "$MODE" work &
  pid=$!
  sleep "$(perl -e 'print 0.02 + rand(0.03)')"
  kill -9 "$pid"
  wait "$pid" 2>/dev/null || true
  [ -f work/target.txt ] || missing=$((missing + 1))
  echo "$MODE run $n of $RUNS: target.txt missing $missing times"
done
rm -rf work
