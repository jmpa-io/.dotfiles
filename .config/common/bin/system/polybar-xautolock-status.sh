#!/usr/bin/env bash
# This script displays in polybar whether auto-lock (xautolock) is running.
# It keeps running (tail = true) and prints again whenever the state changes:
# polybar 3.7 cannot be told to re-run a custom/script module.
#
#   [--mini]  print the short form.

# the toggle script sends USR1 to redraw at once; the timer catches any other change.
trap : USR1

# render sets "line". No subshell: USR1 would kill one.
render() {
  local icon='%{F#E07E7E}🔓%{F-}'
  pgrep -x -u "$UID" xautolock >/dev/null && icon='%{F#7EE081}🔒%{F-}'
  line="🖥️ [$icon]"
  [[ "${1:-}" == "--mini" ]] && line="$icon"
}

last=""
while :; do
  render "${1:-}"
  [[ "$line" != "$last" ]] && { echo "$line" || exit 0; }
  last="$line"
  sleep "${INTERVAL:-1}" &
  wait "$!"
done
