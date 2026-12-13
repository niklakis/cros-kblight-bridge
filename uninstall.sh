#!/usr/bin/env bash
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
  echo "Please run with sudo: sudo ./uninstall.sh" >&2
  exit 1
fi

TARGET_USER="${SUDO_USER:-root}"
USER_HOME="$(getent passwd "$TARGET_USER" | cut -d: -f6 || true)"

systemctl disable --now cros-kblight-bridge.service 2>/dev/null || true
rm -f /etc/systemd/system/cros-kblight-bridge.service \
      /usr/local/bin/cros-kblight-bridge \
      /usr/local/bin/kblight-timer
systemctl daemon-reload

echo "Removed cros-kblight-bridge service and binaries."
if [[ "$TARGET_USER" == "root" ]]; then
  echo "Left config intact at /etc/cros-kblight-bridge.conf (if present)."
elif [[ -n "$USER_HOME" ]]; then
  echo "Left user config intact at $USER_HOME/.config/kblight-timer.conf (if present)."
fi
