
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

## Core baseline and Android compatibility

The build is pinned by default to `Glassyiris/honk` commit `2cca36a1170bbe03bb77c84d8a25b831f547901d`, the source revision used by the Honk4Magisk Android module. This baseline predates the newer mandatory TCP SockOps child-proof attach path that fails with `bpf_link_create: EPERM` on this device. Android netd's shared socket-identity cgroup hooks are skipped, so process-name (`pname`) routing is unavailable; ordinary domain/IP routing and the TC/TPROXY datapath remain the intended path. Do not treat a successful build as proof of runtime interception; validate IPv4/IPv6 TCP and UDP, especially IPv6 WebRTC, on-device.

The source ref can be overridden in workflow dispatch, but the default should remain pinned until a newer core has a verified Android-compatible TCP ownership mechanism.

## Build

The GitHub Actions workflow builds:

- Honk ARM64 core
- Real eBPF object
- Embedded Doona UI
- Android root module ZIP

Mock eBPF mode is not used.
