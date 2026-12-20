#!/usr/bin/env bash
# This script picks how to use a second screen or projector (rofi menu), and shows the choice in a
# notification. The i3 display-switch key calls it.

notify() {
  notify-send -a display -i video-display -t 3000 -h string:x-dunst-stack-tag:display "$1"
}

query=$(xrandr --query) || exit 1
laptop=$(awk '$2 == "connected" && $1 ~ /^eDP/ { print $1; exit }' <<<"$query")
external=$(awk '$2 == "connected" && $1 !~ /^eDP/ { print $1; exit }' <<<"$query")
if [[ -z "$laptop" ]]; then
  notify "No laptop screen found"
  exit 1
fi

if [[ -z "$external" ]]; then
  # switch off any output that is still set up for a screen which has been unplugged.
  while read -r output; do
    xrandr --output "$output" --off
  done < <(awk '$2 == "disconnected" && /[0-9]+x[0-9]+\+/ { print $1 }' <<<"$query")
  xrandr --output "$laptop" --auto --primary
  notify "No external screen connected"
  exit 0
fi

choice=$(printf '%s\n' "Laptop only" "Mirror" "Extend right" "Extend left" "External only" |
  rofi -dmenu -i -p "Screen" -no-custom) || exit 0

case "$choice" in
"Laptop only") xrandr --output "$external" --off --output "$laptop" --auto --primary ;;
"Mirror")
  # scale the laptop picture to the external screen's preferred size.
  size=$(awk -v out="$external" '$1 == out { f = 1; next } f { print $1; exit }' <<<"$query")
  xrandr --output "$laptop" --auto --primary --output "$external" --mode "$size" \
    --scale-from "$(awk -v out="$laptop" '$1 == out { f = 1; next } f { print $1; exit }' <<<"$query")" \
    --same-as "$laptop"
  ;;
"Extend right") xrandr --output "$laptop" --auto --primary --output "$external" --auto --scale 1x1 --right-of "$laptop" ;;
"Extend left") xrandr --output "$laptop" --auto --primary --output "$external" --auto --scale 1x1 --left-of "$laptop" ;;
"External only") xrandr --output "$external" --auto --scale 1x1 --primary --output "$laptop" --off ;;
*) exit 0 ;;
esac || {
  notify "Could not switch screens"
  exit 1
}

notify "Screen: $choice"
