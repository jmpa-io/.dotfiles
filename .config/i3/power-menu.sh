#!/bin/sh
# Shown when the power button is pressed. "Keep on" is first, so Enter or Esc leaves the PC on.
button() { printf '%s\0icon\037%s/.i3/power-icons/%s.svg|' "$1" "$HOME" "$2"; }
choice=$({
  button 'Keep on' keep
  button 'Shut down' off
  button 'Reboot' reboot
  button 'Suspend' suspend
} | rofi -dmenu -sep '|' -show-icons -format i -no-custom -hover-select \
      -me-select-entry '' -me-accept-entry MousePrimary -theme ~/.i3/power-menu.rasi)
case "$choice" in
  1) "$HOME/bin/system/i3exit.sh" shutdown ;;
  2) "$HOME/bin/system/i3exit.sh" reboot ;;
  3) "$HOME/bin/system/i3exit.sh" suspend ;;
esac
