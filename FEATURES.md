# Desktop features

The hotkey popups and lock screen on the i3 desktop.

The pictures come from the clean Arch test container, made by [`test/arch/features-check.sh`](test/arch/features-check.sh).
The container has no laptop hardware, so backlight, touchpad, radios and second screen are
simulated there. The popups and lock screen are the real ones.

## Hotkeys

"Fn" keys are as printed on an ASUS ZenBook UX430.

| Feature | Key | Popup |
| --- | --- | --- |
| Volume up / down | volume keys | ![Volume popup](docs/features/volume.png) |
| Mute | mute key | ![Muted popup](docs/features/volume-muted.png) |
| Screen brightness, 5% steps, never fully off | brightness keys | ![Brightness popup](docs/features/brightness.png) |
| Keyboard light, off plus three levels | Fn+F3 / Fn+F4 | ![Keyboard light popup](docs/features/keyboard-light.png) |
| Screen off (any key wakes it; does not lock) | screen-off key | ![Screen off popup](docs/features/screen-off.png) |
| Touchpad off | touchpad key or `Mod+F9` | ![Touchpad off popup](docs/features/touchpad-off.png) |
| Touchpad on | same key | ![Touchpad on popup](docs/features/touchpad-on.png) |
| Airplane mode on | airplane key | ![Airplane mode on popup](docs/features/airplane-on.png) |
| Airplane mode off | airplane key | ![Airplane mode off popup](docs/features/airplane-off.png) |
| Screenshot, with a preview | `Print` (`Mod+Print` area, `Mod+Shift+Print` window) | ![Screenshot popup](docs/features/screenshot.png) |

Any notification sent without an image gets a default one:

![Default image popup](docs/features/no-image-given.png)

## Second screen

The display key (Fn+F8) or `Mod+p` opens a menu: laptop only, mirror, extend right, extend left
or external only. With nothing plugged in it just says so.

![Second screen menu](docs/features/screen-menu.png)

## Lock screen

Locks after 10 minutes idle.

![Lock screen](docs/features/lock-screen.png)

## Where it lives

- Scripts: [`.config/common/bin/system/`](.config/common/bin/system/)
- Key bindings: [`.config/i3/configs/bindings`](.config/i3/configs/bindings)
- Notification style and images: [`.config/dunst/`](.config/dunst/)

The keyboard light keys are handled by the kernel, so `kbd-light-watch.py` watches the light
instead of binding the keys.

## Updating the pictures

```sh
make test-arch-worktree
cp dist/arch-test/features/*.png docs/features/
```
