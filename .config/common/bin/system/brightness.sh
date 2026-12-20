#!/usr/bin/env bash
# This script changes the screen or keyboard backlight and shows the new level in a notification
# with a level bar. The i3 brightness keys call it.
#
#   screen up|down     change the screen brightness by 5% (never fully off)
#   keyboard up|down   change the keyboard backlight by one level (down to off)

usage() {
  echo "usage: $0 screen|keyboard up|down" >&2
  exit 2
}

case "${1:-}" in
screen) args=(--class=backlight) step=5% min=1 label="Brightness" icon=display-brightness ;;
keyboard) args=(--device='*::kbd_backlight') step=1 min=0 label="Keyboard light" icon=input-keyboard ;;
*) usage ;;
esac

case "${2:-}" in
up) change="+$step" ;;
down) change="$step-" ;;
*) usage ;;
esac

# -m prints "device,class,current,percent,max" for the device after the change.
if ! out=$(brightnessctl "${args[@]}" -m --min-value="$min" set "$change"); then
  notify-send -a brightness -i "$icon" -t 2000 -h "string:x-dunst-stack-tag:$1-brightness" "$label not available"
  exit 1
fi
IFS=, read -r _ _ _ percent _ <<<"$out"

# the stack tag makes each popup replace the last one.
notify-send -a brightness -i "$icon" -t 2000 -h "int:value:${percent%\%}" \
  -h "string:x-dunst-stack-tag:$1-brightness" "$label $percent"
