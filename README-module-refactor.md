# Honk Android module refactor

This branch adds a cellular-WAN supervisor, read-only diagnostics, a KernelSU WebUI page and packaging checks.

## Network behaviour

- Eligible WAN names are limited to `rmnet_dataN` and `ccmniN`.
- The watcher checks IPv4 and IPv6 default routes every five seconds and waits for two consecutive observations before switching.
- When the cellular default route disappears, Honk is stopped. Wi-Fi interfaces are never selected as the module WAN.
- A stable interface change updates only `global.wan_interface` in the persistent config and restarts Honk.
- Android Private DNS is not read or changed by this module.
- `stop` creates a manual-stop marker; `start` or `restart` clears it.

## Commands

Run as root:

```sh
/data/adb/modules/honk-android/scripts/honk-ctl status
/data/adb/modules/honk-android/scripts/honk-ctl restart
/data/adb/modules/honk-android/scripts/honk-ctl stop
/data/adb/modules/honk-android/scripts/honk-ctl diag
/data/adb/modules/honk-android/scripts/honk-ctl preflight
/data/adb/modules/honk-android/scripts/honk-ctl log 100
```

The installed module directory may differ if the manager uses a staged path; use the actual module path shown by KernelSU. The WebUI uses the module ID path `/data/adb/modules/honk-android`.

## WebUI

The module ships `webroot/index.html`, `style.css` and `app.js`. Open it from the KernelSU module WebUI entry. It uses the KernelSU WebUI bridge `window.ksu.exec` to run the included root command wrapper. Doona remains at `http://127.0.0.1:9527/ui/`.

## Persistent files

Configuration, node state and logs live under `/data/adb/honk-android/`. Upgrades must not overwrite the user's `config.dae`. Uninstall keeps this directory unless the user removes it manually.

## Validation and limitations

The build validates shell syntax and checks that the scripts and WebUI assets are included in the ZIP. A successful compile or package does **not** prove the target device's eBPF attachment, IPv6 interception, UDP routing or WebRTC leak protection. Test IPv4 and IPv6 separately on-device. The preflight script is read-only; it does not change forwarding, SELinux or Private DNS.
