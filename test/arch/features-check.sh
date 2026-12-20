#!/usr/bin/env bash
# Checks the hotkey popups and the lock screen in the test container: presses the real keys in
# a headless i3 and reads back what dunst showed. If /out is mounted, a picture of each feature
# is saved to /out/features (these are the images in docs/features).
# Needs the desktop installed first (run-tests.sh does that).
#
# A container has no backlight, radios, touchpad or second screen, so those tools are replaced
# with stubs. Volume uses a real PulseAudio with a silent output.
# Each check prints PASS/FAIL; the exit code is the number of failed checks.
# shellcheck disable=SC2016

# it stops any running desktop first, so refuse to run outside a container.
[[ -f /.dockerenv ]] || {
  echo "features-check.sh only runs in the test container" >&2
  exit 1
}
pkill -u "$(id -u)" -x 'i3|dunst|polybar|Xvfb|i3lock|xautolock'
sleep 2

export DISPLAY=:98
fails=0
pass() { echo "PASS: $1"; }
fail() {
  echo "FAIL: $1"
  fails=$((fails + 1))
}

stubs=$(mktemp -d)
state=$(mktemp -d)
export STATE="$state"
echo 50 >"$state/screen"
echo 1 >"$state/keyboard"
echo 1 >"$state/touchpad"
echo unblocked >"$state/radio"

cat >"$stubs/brightnessctl" <<'STUB'
#!/usr/bin/env bash
case "$*" in *kbd*) f=keyboard max=3 ;; *) f=screen max=100 ;; esac
v=$(cat "$STATE/$f")
change=${!#}
case "$change" in
+*) n=${change#+} && v=$((v + ${n%\%})) ;;
*-) n=${change%-} && v=$((v - ${n%\%})) ;;
esac
((v > max)) && v=$max
((v < 0)) && v=0
echo "$v" >"$STATE/$f"
echo "stub,class,$v,$((v * 100 / max))%,$max"
STUB
cat >"$stubs/rfkill" <<'STUB'
#!/usr/bin/env bash
cat "$STATE/radio"
STUB
cat >"$stubs/xinput" <<'STUB'
#!/usr/bin/env bash
case "$1 $2" in
"list --name-only") echo "Test Touchpad" ;;
"list --id-only") echo 9 ;;
list-props*) echo "  Device Enabled (1):  $(cat "$STATE/touchpad")" ;;
enable*) echo 1 >"$STATE/touchpad" ;;
disable*) echo 0 >"$STATE/touchpad" ;;
esac
STUB
cat >"$stubs/xrandr" <<'STUB'
#!/usr/bin/env bash
case "$1" in
--query) printf 'eDP-1 connected primary 1920x1080+0+0\n   1920x1080 60.00*+\nHDMI-1 connected\n   1920x1080 60.00 +\n' ;;
--output) ;;
*) exec /usr/bin/xrandr "$@" ;;
esac
STUB
cat >"$stubs/xset" <<'STUB'
#!/usr/bin/env bash
[[ "$1" == q ]] && { echo "  Monitor is On"; exit 0; }
[[ "$1" == dpms ]] && exit 0
exec /usr/bin/xset "$@"
STUB
chmod +x "$stubs"/*
export PATH="$stubs:$PATH"

# Xvfb always reports a 1280x1024 monitor: any other screen size misplaces popups and the lock ring.
Xvfb "$DISPLAY" -screen 0 1280x1024x24 >/tmp/xvfb-features.log 2>&1 &
xvfb=$!
sleep 2
eval "$(dbus-launch --sh-syntax)"
pulseaudio --start --exit-idle-time=-1 >/dev/null 2>&1
pactl load-module module-null-sink sink_name=test >/dev/null 2>&1
pactl set-default-sink test
pactl set-sink-mute test 0
pactl set-sink-volume test 50%
i3 -c "$HOME/.i3/config" >/tmp/i3-features.log 2>&1 &
i3pid=$!
sleep 6
pgrep -x dunst >/dev/null || {
  dunst -config "$HOME/.config/dunst/dunstrc" >/tmp/dunst-features.log 2>&1 &
  sleep 2
}

out=
[[ -d /out ]] && out=/out/features && mkdir -p "$out"
shot() { [[ -z "$out" ]] || import -window root -crop "${2:-580x130+700+40}" +repage "$out/$1.png"; }
latest() { dunstctl history | jq -r '.data[0][0].summary.data // empty'; }
shown() { dunstctl count displayed; }

# expect <picture> <summary> <command...>: run it, then check the popup it raised.
expect() {
  local name="$1" want="$2" got
  shift 2
  dunstctl close-all
  dunstctl history-clear
  "$@"
  for _ in $(seq 1 20); do # some take a moment (the screenshot waits a second first).
    [[ "$(shown)" -ge 1 ]] && break
    sleep 0.25
  done
  sleep 0.5
  [[ "$(shown)" -ge 1 ]] && shot "$name"
  dunstctl close-all
  sleep 0.3
  got=$(latest)
  if [[ "$got" == "$want" ]]; then pass "$name: $got"; else fail "$name: wanted '$want', got '$got'"; fi
}
key() { xdotool key "$1"; }

expect volume "Volume 55%" key XF86AudioRaiseVolume
expect volume-muted "Muted" key XF86AudioMute
expect brightness "Brightness 55%" key XF86MonBrightnessUp
expect keyboard-light "Keyboard light 66%" key XF86KbdBrightnessUp
expect touchpad-off "Touchpad off" key 199
expect touchpad-on "Touchpad on" key super+F9
echo blocked >"$state/radio"
expect airplane-on "Airplane mode on" key 255
echo unblocked >"$state/radio"
expect airplane-off "Airplane mode off" key 255
expect screen-off "Screen off" key XF86ScreenSaver
sleep 2
expect screenshot "Screenshot saved" key Print
expect no-image-given "A notification with no image" notify-send "A notification with no image"

# second screen menu.
key XF86Display
sleep 2
if pgrep -x rofi >/dev/null; then pass "screen menu opens"; else fail "screen menu opens"; fi
shot screen-menu 1280x1024+0+0
key Escape
sleep 1

# lock screen: the real i3lock, stopped again afterwards.
"$HOME/bin/system/lock.sh" >/tmp/lock.log 2>&1 &
sleep 6
if pgrep -x i3lock >/dev/null; then pass "lock screen starts"; else fail "lock screen starts"; fi
shot lock-screen 1280x1024+0+0
pkill -u "$(id -u)" -x i3lock

# without the laptop hardware, the scripts should say so.
rm "$stubs/brightnessctl" "$stubs/rfkill" "$stubs/xinput"
if command -v brightnessctl >/dev/null; then pass "brightnessctl is installed"; else fail "brightnessctl is installed"; fi
expect no-touchpad "No touchpad found" "$HOME/bin/system/touchpad-toggle.sh"
# a container shares the host's /sys, so the watcher keeps waiting if the host has the light
# (timeout gives 124) and exits straight away if it does not.
timeout 3 "$HOME/bin/system/kbd-light-watch.py"
rc=$?
if [[ "$rc" == 0 || "$rc" == 124 ]]; then pass "keyboard light watcher runs"; else fail "keyboard light watcher runs (exit $rc)"; fi

kill "$i3pid" "$xvfb" 2>/dev/null
pulseaudio --kill 2>/dev/null
rm -r "$stubs" "$state"
echo "=== FEATURES: $fails check(s) failed"
exit "$fails"
