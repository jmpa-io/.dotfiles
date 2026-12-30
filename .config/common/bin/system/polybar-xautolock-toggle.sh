#!/usr/bin/env bash
# This script turns on, or off, xautolock, then tells the polybar icon to redraw.

running() { pgrep -x -u "$UID" xautolock >/dev/null; }

if running; then
  pkill -x -u "$UID" xautolock
  want=1 # exit status of running() once it has stopped.
else
  "$HOME/bin/system/xautolock-start.sh"
  want=0
fi

# wait (up to 1s) for the change to show, so the icon doesn't read the old state.
for _ in {1..50}; do
  running
  [[ $? == "$want" ]] && break
  sleep 0.02
done

pkill -USR1 -u "$UID" -f '^bash [^ ]*/polybar-xautolock-status\.sh' || true
