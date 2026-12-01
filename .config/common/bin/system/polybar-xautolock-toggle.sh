#!/usr/bin/env bash
# This script turns on, or off, xautolock.

# Check if xautolock is running; Turn it off if it is.
pidFile="$HOME/.xautolock.pid"
refreshModules() {
  polybar-msg action '#xautolock.send.10' >/dev/null
  polybar-msg action '#xautolock-mini.send.10' >/dev/null
}

if [[ -f "$pidFile" ]]; then
  pid=$(<"$pidFile")
  if ps -p "$pid" >/dev/null 2>&1; then
    kill "$pid" && rm -f "$pidFile"
    refreshModules
    exit 0
  fi
fi

# Start xautolock.
"$HOME/bin/system/xautolock-start.sh"
refreshModules

