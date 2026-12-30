#!/usr/bin/env bash
# This script displays in polybar whether auto-lock (xautolock) is running.
# It keeps running (tail = true) and prints again whenever the state changes:
# polybar 3.7 cannot be told to re-run a custom/script module.
#
#   [--mini]  print the short form.

mode="${1:-}"
last=""
told=0

# show prints the icon for "on" or "off", if it changed.
show() {
  local icon='%{F#E07E7E}🔓%{F-}' line
  [[ "$1" == on ]] && icon='%{F#7EE081}🔒%{F-}'
  line="🖥️ [$icon]"
  [[ "$mode" == "--mini" ]] && line="$icon"
  [[ "$line" == "$last" ]] && return 0
  last="$line"
  echo "$line" || exit 0
}

# the toggle script says what it is about to do (USR1: on, USR2: off), so the
# icon changes at once. The next check, a full interval later, confirms it.
trap 'told=1; show on' USR1
trap 'told=1; show off' USR2

check() {
  local state=off
  pgrep -x -u "$UID" xautolock >/dev/null && state=on
  ((told)) || show "$state" # a signal during pgrep wins.
}

while :; do
  if ((told)); then told=0; else check; fi
  sleep "${INTERVAL:-1}" &
  wait "$!"
done
