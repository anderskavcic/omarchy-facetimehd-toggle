#!/bin/bash
#
# Install or uninstall the FaceTime HD Camera on-demand toggle and Omarchy
# top-bar plugin.
#
# Auto-detects PCI device 14e4:1570 so it works across Intel MacBooks using
# the facetimehd driver (MacBook8,1 / 9,1 / 10,1, MacBookAir6,x-7,x,
# MacBookPro11,x-14,x).
#
# Usage:
#   ./install.sh                # install backend, boot power-save defaults, and bar plugin
#   ./install.sh --no-ondemand  # keep facetimehd auto-loading at boot (install toggle only)
#   ./install.sh --uninstall    # remove everything cleanly
set -euo pipefail

here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
user_id="$(id -un)"
plugin_id="${user_id}.facetime-camera"
plugin_dir="$HOME/.config/omarchy/plugins/${plugin_id}"

install_ondemand=1
uninstall=0

for arg in "$@"; do
  case "$arg" in
    --uninstall|-u) uninstall=1 ;;
    --no-ondemand) install_ondemand=0 ;;
    -h|--help)
      sed -n '3,13p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      echo "Unknown option: $arg" >&2
      exit 1
      ;;
  esac
done

if [[ "$uninstall" -eq 1 ]]; then
  echo "==> Removing Omarchy bar plugin (${plugin_id})..."
  omarchy plugin remove "$plugin_id" --yes 2>/dev/null || true
  rm -rf "$plugin_dir"

  echo "==> Removing systemd units, polkit rule, CLI, and boot power-save rules..."
  sudo rm -f /etc/systemd/system/facetimehd-camera-on.service \
             /etc/systemd/system/facetimehd-camera-off.service \
             /etc/polkit-1/rules.d/50-facetimehd-camera.rules \
             /etc/modprobe.d/facetimehd-ondemand.conf \
             /etc/udev/rules.d/99-zz-facetimehd-camera-pm.rules \
             /usr/local/bin/facetimehd-camera
  sudo systemctl daemon-reload
  sudo udevadm control --reload-rules
  echo "Done. Removed ${plugin_id} and backend configuration."
  exit 0
fi

echo "==> Installing facetimehd-camera CLI, systemd oneshot units, and polkit rule..."
sudo install -Dm755 "$here/facetimehd-camera" /usr/local/bin/facetimehd-camera
sudo install -Dm644 "$here/systemd/facetimehd-camera-on.service" /etc/systemd/system/facetimehd-camera-on.service
sudo install -Dm644 "$here/systemd/facetimehd-camera-off.service" /etc/systemd/system/facetimehd-camera-off.service
sudo install -Dm644 "$here/polkit/50-facetimehd-camera.rules" /etc/polkit-1/rules.d/50-facetimehd-camera.rules
sudo systemctl daemon-reload

if [[ "$install_ondemand" -eq 1 ]]; then
  echo "==> Installing on-demand boot config (blacklist facetimehd + PCI D3 power/control=auto)..."
  sudo install -Dm644 "$here/conf/facetimehd-ondemand.conf" /etc/modprobe.d/facetimehd-ondemand.conf
  sudo install -Dm644 "$here/conf/99-zz-facetimehd-camera-pm.rules" /etc/udev/rules.d/99-zz-facetimehd-camera-pm.rules
  sudo udevadm control --reload-rules
  sudo udevadm trigger --subsystem-match=pci --attr-match=vendor=0x14e4 --attr-match=device=0x1570 || true
fi

echo "==> Installing Omarchy bar plugin into ${plugin_dir}..."
mkdir -p "$plugin_dir/i18n"
sed "s/__USER__/${user_id}/g" "$here/plugin/manifest.json" >"$plugin_dir/manifest.json"
sed "s/__USER__/${user_id}/g" "$here/plugin/BarWidget.qml" >"$plugin_dir/BarWidget.qml"
install -m 0644 "$here/plugin/i18n/en.json" "$plugin_dir/i18n/en.json"

omarchy plugin validate "$plugin_dir"
omarchy bar put "$plugin_id" --section centerEnd --before omarchy.elsewhen 2>/dev/null \
  || omarchy bar put "$plugin_id" --section centerEnd
omarchy-shell shell reloadPlugins >/dev/null 2>&1 || true

echo "Done! Click the camera icon next to the Clock (or run 'facetimehd-camera toggle') to switch the camera on/off."
