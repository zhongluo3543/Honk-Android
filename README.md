
# Honk Android Edition

Android ARM64 transparent proxy module based on official Honk.

## Target device

- Device: OnePlus PLZ110
- Android: 17
- Kernel: Linux 6.12.69
- ABI: arm64-v8a
- Root: KernelSU / Magisk compatible module format
- UI: Embedded Doona

## Network policy

- Cellular interface only.
- Wi-Fi interfaces remain direct.
- Supports rmnet_dataN and ccmniN interface detection.
- Automatically detects cellular interface changes.
- Restarts Honk when the selected WAN interface changes.
- Does not modify Android Private DNS.

## Installation

1. Open GitHub Actions.
2. Run Honk-Android build.
3. Select a tested Honk source ref.
4. Download Honk-Android-arm64 artifact.
5. Verify the SHA256 file.
6. Install the ZIP using KernelSU or Magisk.
7. Reboot the device.
8. Open http://127.0.0.1:9527/ui/

## Persistent data

User configuration and state are stored in:

/data/adb/honk-android/

- config.dae
- data/
- log/

The module preserves the existing configuration during upgrades.

## Cellular interface detection

The service checks IPv4 and IPv6 default routes in Android routing tables.

Only rmnet_dataN and ccmniN are eligible.

Wi-Fi interfaces such as wlan0 are never selected as WAN.

The service checks every five seconds and restarts Honk after a stable interface change.

## IPv6

IPv6 support depends on the upstream Honk eBPF datapath and the target Android kernel.

A successful build does not prove that all IPv6 UDP and WebRTC traffic is intercepted.

IPv6 WebRTC must be tested independently.

## Private DNS

This module never changes Android Private DNS.

Keep the Android Private DNS setting manually disabled as desired.

## Build

The GitHub Actions workflow builds:

- Honk ARM64 core
- Real eBPF object
- Embedded Doona UI
- Android root module ZIP

Mock eBPF mode is not used.
