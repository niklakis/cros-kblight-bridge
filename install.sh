#!/usr/bin/env bash
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
  echo "Please run with sudo: sudo ./install.sh" >&2
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET_USER="${SUDO_USER:-$(id -nu "${PKEXEC_UID:-0}")}"
USER_HOME="$(getent passwd "$TARGET_USER" | cut -d: -f6)"

if [[ -z "$USER_HOME" ]]; then
  echo "Could not resolve home directory for user '$TARGET_USER'" >&2
  exit 1
fi

if [[ "$TARGET_USER" == "root" ]]; then
  CONFIG_PATH="/etc/cros-kblight-bridge.conf"
else
  CONFIG_PATH="$USER_HOME/.config/kblight-timer.conf"
  install -d -m 0755 -o "$TARGET_USER" -g "$TARGET_USER" "$USER_HOME/.config"
fi

if [[ ! -e "$CONFIG_PATH" ]]; then
  cat << 'EOF' > "$CONFIG_PATH"
# Keyboard Backlight Auto-Off Timer Settings
# Changes take effect immediately when you save this file (no restart needed).

# Seconds of keyboard/touchpad inactivity before turning the backlight off (0 = disabled)
timeout_seconds = 30

# true = only auto-off on battery (stays on while plugged in)
# false = auto-off on both battery and AC power
battery_only = false

# true = wake backlight on both keyboard presses and touchpad touches
# false = wake backlight on keyboard presses only
wake_on_touchpad = true

# true = smoothly fade the backlight in and out
# false = switch on and off instantly
smooth_fade = true

# Fade duration in milliseconds (only used when smooth_fade = true)
fade_ms = 350
EOF
  if [[ "$TARGET_USER" != "root" ]]; then
    chown "$TARGET_USER:$TARGET_USER" "$CONFIG_PATH"
  fi
  chmod 0644 "$CONFIG_PATH"
fi

install -m 0755 "$SCRIPT_DIR/cros-kblight-bridge" /usr/local/bin/cros-kblight-bridge
install -m 0755 "$SCRIPT_DIR/kblight-timer" /usr/local/bin/kblight-timer

sed "s|@CONFIG_PATH@|$CONFIG_PATH|g" \
  "$SCRIPT_DIR/cros-kblight-bridge.service.in" \
  > /etc/systemd/system/cros-kblight-bridge.service
chmod 0644 /etc/systemd/system/cros-kblight-bridge.service

systemctl daemon-reload
systemctl enable --now cros-kblight-bridge.service

echo "Installed and started cros-kblight-bridge.service"
echo "Config file: $CONFIG_PATH"
echo "Run 'kblight-timer status' (no sudo needed) to view or change settings."
