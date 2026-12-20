#!/usr/bin/env bash
# This script turns the screen off and shows a notification before it goes off and after it comes
# back. Any key or mouse movement wakes the screen. It does not lock the machine. The i3 screen-off
# key calls it.

notify() {
  notify-send -a screen -i video-display -t 2000 -h string:x-dunst-stack-tag:screen "$1"
}

# only one at a time: a second press while the first is waiting does nothing.
exec 9>"${XDG_RUNTIME_DIR:-/tmp}/screen-off.lock"
flock -n 9 || exit 0

notify "Screen off"
sleep 1
if ! xset dpms force off 2>/dev/null; then
  notify "Could not turn the screen off"
  exit 1
fi
sleep 1
while xset q | grep -qE 'Monitor is (Off|Standby|Suspend)'; do sleep 0.5; done
notify "Screen on"
