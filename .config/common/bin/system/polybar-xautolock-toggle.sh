#!/usr/bin/env bash
# This script turns on, or off, xautolock. It tells the polybar icon first, as
# xautolock takes a moment to start or stop.

tell() { pkill "-$1" -u "$UID" -f '^bash [^ ]*/polybar-xautolock-status\.sh' || true; }

if pgrep -x -u "$UID" xautolock >/dev/null; then
  tell USR2
  pkill -x -u "$UID" xautolock
else
  tell USR1
  "$HOME/bin/system/xautolock-start.sh"
fi
