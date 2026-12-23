# omarchy-facetimehd-toggle

On-demand **FaceTime HD camera** toggle and top-bar widget for **Omarchy 4.6.2+** on Intel MacBooks.

## Why

The `facetimehd` (`bcwc-pcie`) driver for Apple's Broadcom 1570 FaceTime HD camera (`14e4:1570`) does not implement PCI runtime PM and disables PCIe ASPM, keeping the camera ISP powered in `D0` continuously — roughly **0.8–1.5 W of idle battery draw** even when no app is using the webcam.

This package keeps `facetimehd` unloaded at boot so the PCI device sleeps in `D3`, and adds a one-click, passwordless toggle button directly to the right of the Clock in the Omarchy top bar (plus a CLI).

- **OFF:** dimmed crossed-out camera icon (`󰕨`), driver unloaded, PCI `14e4:1570` set to `power/control=auto`.
- **ON:** lit camera icon (`󰕧`, matching Omarchy's built-in bar indicators), `facetimehd` loaded and `/dev/video0` ready for browsers/video calls.
- **Right-click:** refreshes state from `/sys/module/facetimehd`.

## Supported Hardware & Prerequisites

- Any Intel MacBook with the PCIe Broadcom 1570 FaceTime HD camera (**PCI ID `14e4:1570`**) — e.g. `MacBook8,1`, `MacBook9,1`, `MacBook10,1`, `MacBookAir6,x`–`7,x`, `MacBookPro11,x`–`14,x`.
  - PCI bus address is auto-detected from sysfs (`02:00.0` on `MacBook8,1`, `03:00.0` on `MacBook9,1`, etc.).
- **Omarchy 4.6.2+** with `facetimehd` DKMS driver and firmware already installed (Omarchy sets this up automatically on supported MacBooks).
- User in the `wheel` group (for the passwordless polkit rule limited strictly to the two camera oneshot units).

### Tested Machines

| Model | PCI Address | Omarchy / Kernel | Status |
|---|---|---|---|
| **MacBook8,1** (Retina 12", Early 2015) | `0000:02:00.0` | Omarchy `4.6.2` · `7.3.10-6-omarchy` | ✅ Tested & verified |
| **MacBook9,1** (Retina 12", Early 2016) | `0000:03:00.0` | Omarchy `4.6.2` · `7.3.10-5-omarchy` | ✅ Tested & verified |

## Install

```sh
git clone https://github.com/anderskavcic/omarchy-facetimehd-toggle.git
cd omarchy-facetimehd-toggle
./install.sh
```

By default, `./install.sh` installs:
1. `/usr/local/bin/facetimehd-camera` — CLI helper (`on`, `off`, `toggle`, `status`, `--is-on`).
2. `/etc/systemd/system/facetimehd-camera-{on,off}.service` — oneshot systemd services.
3. `/etc/polkit-1/rules.d/50-facetimehd-camera.rules` — allows active local `wheel` users to start those two units without a password prompt.
4. `/etc/modprobe.d/facetimehd-ondemand.conf` (`blacklist facetimehd`) + `/etc/udev/rules.d/99-zz-facetimehd-camera-pm.rules` (`power/control=auto`) — keeps the camera asleep on boot until toggled on. Pass `--no-ondemand` to skip this step.
5. `~/.config/omarchy/plugins/<user>.facetime-camera/` — QML bar widget placed in `centerEnd` right of `omarchy.clock`.

> Compatible with Omarchy's `omarchy-system-sleep-facetimehd` hibernate guard (an unloaded camera stays unloaded across suspend/hibernate).

## Usage

- **Top bar:** left-click the camera icon next to the Clock to toggle on/off; right-click to refresh.
- **CLI:**
  ```sh
  facetimehd-camera on       # wake PCI device + load facetimehd
  facetimehd-camera off      # unload facetimehd + allow PCI D3 sleep
  facetimehd-camera toggle   # switch state
  facetimehd-camera status   # show driver & PCI power state
  ```
- **Quick camera test (when on):**
  ```sh
  mpv av://v4l2:/dev/video0 --profile=low-latency --untimed
  ```
  Close any app using `/dev/video0` before toggling the camera back off. If Chrome/Chromium was already open before toggling the camera on, restart it (or enable `chrome://flags/#enable-webrtc-pipewire-camera`) so sites like Google Meet detect the newly enabled camera.

## Moving the Widget

Reposition anywhere on the bar with Omarchy's built-in bar CLI:

```sh
omarchy bar move "$(id -un).facetime-camera" --section right
```

## Uninstall

```sh
./install.sh --uninstall
```

## Credits

Built with **Google Gemini Neon**.

## License

MIT — see [LICENSE](LICENSE).
