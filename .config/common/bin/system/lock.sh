#!/usr/bin/env bash
# uses i3lock to lock the screen on this machine.

# check deps.
hash i3lock || {
  echo "missing i3lock"
  exit 1
}

# colors.
# shellcheck disable=SC2034  # some colors unused directly but kept for reference/future use
yellow="#f1fa8c"
orange="#ffb86c"
red="#ff5555"
magenta="#ff79c6"
blue="#6272a4"
cyan="#8be9fd"
green="#50fa7b"
grey="#44475a"

# background: the blurred screen with a boxed info panel under the ring. Falls
# back to i3lock's own blur if scrot/imagemagick are missing or fail: the screen
# must lock either way.
bg="$(mktemp --suffix=.png)"
trap 'rm -f "$bg"' EXIT

# every size is designed at 768px tall, then scaled by screen height and by
# "zoom" (percent): lower zoom for a smaller lock screen.
zoom=70
pct=$zoom
sc() { echo $(($1 * pct / 100)); }
# the ring and everything in it, shrunk to the width of the info box.
ring=100
rs() { echo $(($(sc "$1") * ring / 100)); }
bgArgs=(--blur 10)
indArgs=()
if hash magick scrot 2>/dev/null && scrot -o "$bg" 2>/dev/null &&
  read -r w h < <(magick identify -format '%w %h\n' "$bg"); then
  # i3lock draws the ring on the first monitor, the screenshot spans all of them: centre on that monitor.
  mw=$w mh=$h mx=0 my=0
  [[ "$(xrandr --listmonitors 2>/dev/null)" =~ 0:[^$'\n']*\ ([0-9]+)/[0-9]+x([0-9]+)/[0-9]+\+([0-9]+)\+([0-9]+) ]] &&
    mw=${BASH_REMATCH[1]} mh=${BASH_REMATCH[2]} mx=${BASH_REMATCH[3]} my=${BASH_REMATCH[4]}
  pct=$((mh * zoom / 768))
  user="${USER:-$(id -un)}"
  up="$(uptime -p 2>/dev/null | sed 's/^up //')"
  font=FiraCode-Nerd-Font-Reg fs=$(sc 18) rowH=$(sc 27) titleH=$(sc 26) pad=$(sc 18)
  # monospace: measure one char, then size the box from the longest value.
  read -r charW16 _ < <(magick -font "$font" -pointsize "$fs" label:'################' -format '%w %h\n' info:)
  charW=$((charW16 / 16 + 1))
  keyW=$((charW * 8))
  longest=$(printf '%s\n' "$user@${HOSTNAME%%.*}" "$(date '+%H:%M')" "$up" | awk '{ if (length($0) > m) m = length($0) } END { print m }')
  boxW=$((pad * 2 + keyW + charW * longest)) boxH=$((titleH + $(sc 12) + rowH * 3 + $(sc 4)))
  ring=$((boxW * 100 / (2 * $(sc 200) + $(sc 16))))
  radius=$(rs 200)
  # lift the ring so ring + info panel are centred on screen as one group.
  lift=$((boxH / 2 + $(sc 12)))
  cx=$((mx + mw / 2)) cy=$((my + mh / 2 - lift))
  boxX=$((cx - boxW / 2)) boxTop=$((cy + radius + $(sc 24))) tx=$((cx - boxW / 2 + pad))
  rowsTop=$((boxTop + titleH + $(sc 12)))
  # no -gravity: -annotate then positions by baseline, so mixed glyph heights line up.
  row() { # key value index
    printf -- '-fill\n#8be9fd\n-annotate\n+%d+%d\n%s\n-fill\n#f8f8f2\n-annotate\n+%d+%d\n%s\n' \
      "$tx" "$((rowsTop + ($3 + 1) * rowH - $(sc 8)))" "$1" "$((tx + keyW))" "$((rowsTop + ($3 + 1) * rowH - $(sc 8)))" "$2"
  }
  mapfile -t rows < <(
    row user "$user@${HOSTNAME%%.*}" 0
    row locked "$(date '+%I:%M %p %Z')" 1
    row uptime "$up" 2
  )
  magick "$bg" -blur 0x10 -fill '#282a3659' -draw "rectangle 0,0 $w,$h" \
    -fill '#282a36e6' -stroke '#bd93f9' -strokewidth 2 \
    -draw "roundrectangle $boxX,$boxTop $((boxX + boxW)),$((boxTop + boxH)) $(sc 12),$(sc 12)" \
    -stroke none -fill '#44475a' -draw "rectangle $((boxX + 2)),$((boxTop + titleH)) $((boxX + boxW - 2)),$((boxTop + titleH + 1))" \
    -fill '#ff5555' -draw "circle $((boxX + $(sc 18))),$((boxTop + $(sc 13))) $((boxX + $(sc 18) + $(sc 5))),$((boxTop + $(sc 13)))" \
    -fill '#f1fa8c' -draw "circle $((boxX + $(sc 36))),$((boxTop + $(sc 13))) $((boxX + $(sc 36) + $(sc 5))),$((boxTop + $(sc 13)))" \
    -fill '#50fa7b' -draw "circle $((boxX + $(sc 54))),$((boxTop + $(sc 13))) $((boxX + $(sc 54) + $(sc 5))),$((boxTop + $(sc 13)))" \
    -font "$font" -pointsize "$fs" "${rows[@]}" "$bg" 2>/dev/null &&
    bgArgs=(--image="$bg") &&
    indArgs=(--ind-pos="x+w/2:y+h/2-$lift")
fi

# "n/max" failed-attempt counter: needs the patched i3lock-color (see
# docs/tools.md); stock i3lock only draws the bare number.
attemptsArgs=()
if grep -aq -- attempts-text "$(command -v i3lock)"; then
  max=$(sed -nE 's/^[[:space:]]*deny[[:space:]]*=[[:space:]]*([0-9]+).*/\1/p' /etc/security/faillock.conf 2>/dev/null | tail -1)
  attemptsArgs=(--attempts-text="%d/${max:-6}" --attempts-size="$(rs 30)")
fi

# lock screen.
i3lock \
  "${bgArgs[@]}" \
  --time-str="%I:%M %p" \
  --date-str="%A, %-d %B %Y" \
  --screen 1 \
  --clock \
  --indicator \
  --ignore-empty-password \
  --show-failed-attempts \
  "${attemptsArgs[@]}" \
  --pointer=default \
  --line-uses-ring \
  --pass-media-keys \
  --pass-screen-keys \
  --pass-volume-keys \
  --pass-power-keys \
  --radius="$(rs 200)" \
  --ring-width="$(rs 16)" \
  --time-font="FiraCode Nerd Font Propo SemBd" \
  --date-font="FiraCode Nerd Font" \
  --layout-font="FiraCode Nerd Font" \
  --time-pos="ix:iy+$(rs 52)" \
  --date-pos="tx:ty+$(rs 37)" \
  --verif-font="FiraCode Nerd Font" \
  --wrong-font="FiraCode Nerd Font" \
  --greeter-font="FiraCode Nerd Font" \
  --greeter-size="$(rs 84)" \
  --greeter-pos="ix-$(rs 34):iy-$(rs 27)" \
  --greeter-align=1 \
  --greeter-color="$green" \
  "${indArgs[@]}" \
  --time-size="$(rs 58)" \
  --date-size="$(rs 19)" \
  --verif-pos="ix:iy+$(rs 132)" \
  --wrong-pos="ix:iy+$(rs 132)" \
  --status-pos="ix:iy+$(rs 132)" \
  --verif-size="$(rs 22)" \
  --wrong-size="$(rs 22)" \
  \
  --greeter-text="" \
  --verif-text="Checking..." \
  --wrong-text="Wrong password" \
  --noinput="Please type your password." \
  --lock-text="Locking..." \
  --lockfailed-text="Locking failed!" \
  \
  --insidever-color="$grey" \
  --insidewrong-color="$grey" \
  --inside-color="$grey" \
  --ringver-color="$green" \
  --ringwrong-color="$red" \
  --ring-color="$blue" \
  --keyhl-color="$magenta" \
  --bshl-color="$orange" \
  --separator-color="$grey" \
  --verif-color="$green" \
  --wrong-color="$red" \
  --modif-color="$red" \
  --layout-color="$blue" \
  --date-color="$cyan" \
  --time-color="$magenta"
