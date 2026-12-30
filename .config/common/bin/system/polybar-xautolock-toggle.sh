#!/usr/bin/env bash
# This script turns on, or off, xautolock.
# The polybar icon notices the change by itself.

# Turn it off if it is running.
if pkill -x -u "$UID" xautolock; then
  exit 0
fi

# Start xautolock.
exec "$HOME/bin/system/xautolock-start.sh"
