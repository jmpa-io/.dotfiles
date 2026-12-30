#!/usr/bin/env bash
# This script sets up autolocking to lock this machine after 'x' amount of time.
#
# PLEASE NOTE: This script is intended to run:
# - at system boot (by i3).
# - when toggled (by polybar).

# Exit early if xautolock is already running.
pgrep -x -u "$UID" xautolock >/dev/null && exit 0

# Start xautolock.
xautolock -time 10 -locker "$HOME/bin/system/lock.sh" &
disown
