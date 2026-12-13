# cros-kblight-bridge

A lightweight Linux daemon + zero-`sudo` CLI that drives ChromeOS EC PWM keyboard backlights directly via `/dev/cros_ec` (`EC_CMD_PWM_SET_DUTY`), with UPower/KDE brightness sync, lid & sleep handling, smooth fading, and a configurable inactivity auto-off timer.

## Why?

On some Chromebooks running MrChromebox UEFI + EC-RW firmware (notably **HP Elite Dragonfly Chromebook / `redrix`**), `kblight.drv` stays uninitialized after the RO → RW sysjump in S0, causing `EC_CMD_PWM_SET_KEYBOARD_BACKLIGHT` (and `/sys/class/leds/chromeos::kbd_backlight`) to silently do nothing while `EC_CMD_PWM_SET_DUTY` still works directly.

`cros-kblight-bridge` keeps your desktop brightness keys, KDE/GNOME sliders, lid switch, and sleep/resume working without disabling `EC-RW` (keeping `+tbt5` and newer EC fixes intact) — and doubles as a smooth ChromeOS-style auto-off keyboard backlight timer for any Chromebook with `/dev/cros_ec` PWM backlighting.

## Features

- **Direct `/dev/cros_ec` ioctl (`EC_CMD_PWM_SET_DUTY`):** Sub-millisecond updates with no subprocess overhead (`ectool` optional fallback).
- **Desktop integration:** Listens to `org.freedesktop.UPower.KbdBacklight` (`BrightnessChanged`), `LidIsClosed`, `OnBattery`, and `systemd-logind` `PrepareForSleep`.
- **Smooth perceptual fading:** ~60 fps gamma-corrected ramp (default `350 ms`, toggleable).
- **Event-driven idle timer:** Passively watches keyboard (`evdev` `EV_KEY`) and touchpad activity (`0%` polling overhead), automatically handles `keyd` / input hotplugs.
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

Configure anytime without `sudo` — changes apply immediately:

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
