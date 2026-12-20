#!/usr/bin/env bash
# This script turns the touchpad off or on and shows which in a notification. The i3 touchpad key
# calls it. An external mouse is not affected.

# xinput prefixes the name of a disabled device with a marker, so strip it before the lookup.
missing() {
  notify-send -a touchpad -i "$HOME/.dotfiles/.config/dunst/icons/touchpad-off.svg" -t 2000 -h string:x-dunst-stack-tag:touchpad "No touchpad found"
  exit 1
}

name=$(xinput list --name-only | grep -m1 -i 'touchpad' | sed 's/^∼ //')
[[ -n "$name" ]] || missing
id=$(xinput list --id-only "$name") || missing

if xinput list-props "$id" | grep -qE 'Device Enabled.*:[[:space:]]*1$'; then
  xinput disable "$id" || exit 1
  text="Touchpad off" icon=touchpad-off
else
  xinput enable "$id" || exit 1
  text="Touchpad on" icon=touchpad-on
fi

notify-send -a touchpad -i "$HOME/.dotfiles/.config/dunst/icons/$icon.svg" -t 2000 -h string:x-dunst-stack-tag:touchpad "$text"
