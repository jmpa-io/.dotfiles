#!/usr/bin/env bash
# This script shows whether airplane mode is on in a notification. The i3 airplane key calls it.
# It only reports: the kernel already switches the radios when that key is pressed, so toggling
# here as well would undo it.

sleep 0.5 # give the kernel time to switch.
states=$(rfkill -n -o SOFT 2>/dev/null)
if [[ -z "$states" ]]; then
  notify-send -a airplane -i "$HOME/.dotfiles/.config/dunst/icons/airplane-off.svg" -t 2000 \
    -h string:x-dunst-stack-tag:airplane "No wireless radios found"
  exit 1
fi

# airplane mode is on when no radio is left unblocked.
if grep -qw unblocked <<<"$states"; then
  text="Airplane mode off" icon=airplane-off
else
  text="Airplane mode on" icon=airplane-on
fi

notify-send -a airplane -i "$HOME/.dotfiles/.config/dunst/icons/$icon.svg" -t 2000 \
  -h string:x-dunst-stack-tag:airplane "$text"
