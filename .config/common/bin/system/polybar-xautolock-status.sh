#!/usr/bin/env bash
# This script displays in polybar whether auto-lock (xautolock) is running.
# It keeps running (tail = true) and prints again whenever the state changes:
# polybar 3.7 cannot be told to re-run a custom/script module.
#
#   [--mini]  print the short form.

render() {
  local icon='%{F#E07E7E}🔓%{F-}'
  pgrep -x -u "$UID" xautolock >/dev/null && icon='%{F#7EE081}🔒%{F-}'
  [[ "${1:-}" == "--mini" ]] && echo "$icon" || echo "🖥️ [$icon]"
}

last=""
while :; do
  line=$(render "${1:-}")
  [[ "$line" != "$last" ]] && { echo "$line" || exit 0; }
  last="$line"
  sleep "${INTERVAL:-1}"
done
