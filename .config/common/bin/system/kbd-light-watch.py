#!/usr/bin/env python3
"""Shows a notification when the keyboard light keys are pressed.

On ASUS laptops the kernel handles those keys itself, so X (and i3) never see them. The kernel
signals each press on the LED's brightness_hw_changed file, which this script waits on.
Started by i3; a second copy exits straight away.
"""

import fcntl
import glob
import os
import select
import subprocess
import sys


def read(path):
    with open(path) as f:
        return int(f.read())


def main():
    leds = glob.glob("/sys/class/leds/*::kbd_backlight")
    if not leds or not os.path.exists(f"{leds[0]}/brightness_hw_changed"):
        return 0  # nothing to watch on this machine.
    led = leds[0]

    lock = open(f"{os.environ.get('XDG_RUNTIME_DIR', '/tmp')}/kbd-light-watch.lock", "w")
    try:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        return 0

    changed = os.open(f"{led}/brightness_hw_changed", os.O_RDONLY)
    poller = select.poll()
    poller.register(changed, select.POLLPRI | select.POLLERR)
    while True:
        # reading re-arms the wait; it fails until the first key press, which is fine.
        try:
            os.lseek(changed, 0, os.SEEK_SET)
            os.read(changed, 16)
        except OSError:
            pass
        poller.poll()
        percent = read(f"{led}/brightness") * 100 // read(f"{led}/max_brightness")
        subprocess.run(
            ["notify-send", "-a", "brightness", "-i", "input-keyboard", "-t", "2000",
             "-h", f"int:value:{percent}",
             "-h", "string:x-dunst-stack-tag:keyboard-brightness",
             f"Keyboard light {percent}%"],
            check=False,
        )


if __name__ == "__main__":
    sys.exit(main())
