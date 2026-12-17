# cros-kblight-bridge

A lightweight Linux daemon + zero-`sudo` CLI for ChromeOS EC PWM keyboard backlights, providing a configurable inactivity auto-off timer, smooth perceptual fading, and automatic UPower/EC PWM bridging when needed.

## Why?

On older MrChromebox UEFI + EC-RW builds for some Brya Chromebooks (such as **HP Elite Dragonfly Chromebook / `redrix`** on `2609.3`, tracked in [MrChromebox/firmware#1069](https://github.com/MrChromebox/firmware/issues/1069)), missing `CONFIG_KBLIGHT_HOOK_INIT` left `kblight.drv` uninitialized after the RO -> RW sysjump in S0. That caused `EC_CMD_PWM_SET_KEYBOARD_BACKLIGHT` (and `/sys/class/leds/chromeos::kbd_backlight`) to do nothing unless `EC-RW` was disabled or bypassed via `EC_CMD_PWM_SET_DUTY`.

That firmware bug is now fixed in the `20261212` RC / `2612.0+` builds, so the PWM bridge workaround is no longer required on fixed firmware for basic backlight control. `cros-kblight-bridge` automatically detects which firmware behavior you are running:

- **Native mode (fixed `2612.0+` / `20261212` RC / stock EC):** Detected automatically via `EC_CMD_PWM_GET_KEYBOARD_BACKLIGHT`. Leaves manual brightness keys and desktop sliders completely to the native kernel/EC driver while adding a ChromeOS-style inactivity auto-off timer, keyboard/touchpad wake, and smooth 60 fps fading.
- **Bridge mode (unfixed EC-RW such as `2609.3`):** Automatically falls back to full UPower -> `/dev/cros_ec` PWM bridging (`EC_CMD_PWM_SET_DUTY`) plus the idle timer and smooth fade, without needing to disable `EC-RW` (keeping `+tbt5` and newer EC fixes intact).

## Features

- **Automatic native vs. bridge detection:** Probes `EC_CMD_PWM_GET_KEYBOARD_BACKLIGHT` on startup and resume so fixed firmware stays native and older firmware bridges seamlessly.
- **Direct `/dev/cros_ec` ioctl (`EC_CMD_PWM_SET_DUTY`):** Sub-millisecond PWM updates with no subprocess overhead (`ectool` optional fallback).
- **Desktop integration:** Listens to `org.freedesktop.UPower.KbdBacklight` (`BrightnessChanged`), `LidIsClosed`, `OnBattery`, and `systemd-logind` `PrepareForSleep`.
- **Smooth perceptual fading:** ~60 fps gamma-corrected ramp (default `350 ms`, toggleable).
- **Event-driven idle timer:** Passively watches keyboard (`evdev` `EV_KEY`) and touchpad activity (`0%` polling overhead), automatically handles `keyd` / input hotplugs.
- **Tablet-mode shutoff:** Watches `EV_SW` (`SW_TABLET_MODE`) switches to turn the keyboard backlight off while folded into tablet mode and restore it when returning to laptop mode.
- **Live-reloaded user config:** Edit `~/.config/kblight-timer.conf` or run `kblight-timer` without `sudo` or service restarts.

## Requirements

- Linux with `/dev/cros_ec`
- `python3` and PyGObject (`python-gobject` on Arch/CachyOS, `python3-gi` on Debian/Ubuntu)
- UPower (`upower`)
- Optional: `ectool` (fallback only)

## Install

```bash
git clone https://github.com/niklakis/cros-kblight-bridge.git
cd cros-kblight-bridge
sudo ./install.sh
```

`install.sh` installs:
- `/usr/local/bin/cros-kblight-bridge`
- `/usr/local/bin/kblight-timer`
- `/etc/systemd/system/cros-kblight-bridge.service`
- `~/.config/kblight-timer.conf` (created with defaults if missing, owned by your user)

## Usage

Configure anytime without `sudo`; changes apply immediately:

```bash
kblight-timer                  # Show current settings
kblight-timer 15               # Auto-off after 15 seconds of inactivity
kblight-timer off              # Disable auto-off timer (sets 0)
kblight-timer battery on|off   # Only auto-off on battery (stays on when plugged in)
kblight-timer touchpad on|off  # Toggle waking backlight on touchpad touches
kblight-timer fade on|off      # Toggle smooth fade vs. instant switch
kblight-timer fade 500         # Enable smooth fade with custom duration (50..5000 ms)
```

Or edit `~/.config/kblight-timer.conf` directly in any text editor and save:

```ini
timeout_seconds = 30
battery_only = false
wake_on_touchpad = true
smooth_fade = true
fade_ms = 350
```

## Uninstall

```bash
sudo ./uninstall.sh
```
