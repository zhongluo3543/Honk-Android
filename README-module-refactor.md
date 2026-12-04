# Honk Android module

This branch uses the honk4magisk runtime-management model, adapted to the persistent
`/data/adb/honk-android` layout and the Android 17 / Linux 6.12 device target.

## External runtime settings

The settings file is installed at:

`/data/adb/honk-android/honk.conf`

It is separate from Doona's `config.dae`, so policy switches can be changed without
rewriting nodes, subscriptions, groups or routing rules.

| Setting | Default | Meaning |
|---|---:|---|
| `HONK_IPV6_PROXY` | `1` | `1`: IPv6 follows normal Honk routing rules. `0`: insert `dip('::/0') -> direct` before user routing rules. IPv6 and eBPF remain enabled. |
| `HONK_CELLULAR_ONLY` | `1` | `1`: only `rmnet_dataN` / `ccmniN` are eligible; Wi-Fi remains direct. `0`: follow Android's selected default network, so Wi-Fi can be proxied. |
| `HONK_ALLOW_LEGACY_KERNEL` | `0` | Allow the reference 6.6 compatibility gate. Keep `0` on this device's 6.12.69 kernel. |
| `HONK_SKIP_CGROUP` | `1` | Skip cgroup socket-identity hooks owned by Android netd. Process-name routing is unavailable. |
| `HONK_MANAGE_PRIVATE_DNS` | `0` | Must remain `0`; the module never modifies Android Private DNS. |
| `HONK_SET_PERMISSIVE` | `0` | Keep SELinux Enforcing. |
| `HONK_PAUSE_ON_VPN` | `1` | Pause while a VPN-like default route is detected. |
| `HONK_SELF_TEST` | `0` | Do not roll back based on generic connectivity tests. |
| `HONK_LOG_LEVEL` | `info` | Honk log verbosity. |
| `HONK_WATCH_INTERVAL` | `5` | Network watcher interval in seconds. |
| `HONK_WAN_STABLE_COUNT` | `2` | Stable observations required before switching WAN. |
| `HONK_WAN_AUTO` | `1` | Update `wan_interface` from the selected eligible network. |

The two primary switches can also be changed from the KernelSU WebUI. CLI equivalents:

```sh
su -c 'honk-ctl config set ipv6_proxy 0'
su -c 'honk-ctl config set ipv6_proxy 1'
su -c 'honk-ctl config set cellular_only 0'
su -c 'honk-ctl config set cellular_only 1'
su -c 'honk-ctl status'
su -c 'honk-ctl diag'
su -c 'honk-ctl log 120'
```

Changing either policy switch saves `honk.conf` and restarts Honk. Direct edits to other
settings take effect on the next restart.

The default DAE config also uses `so_mark_from_dae: 0x200000`, outside Android netd's reserved low fwmark bits.

## Runtime lifecycle

The persistent controller is installed at `/data/adb/honk-android/scripts/`. It follows
the honk4magisk startup sequence:

1. Check kernel version, BTF, required files, tools, namespace availability and SELinux.
2. Select the eligible WAN and update only `global.wan_interface`.
3. Apply the generated IPv6 direct/proxy policy.
4. Prepare Android CA certificates.
5. Mount a private bpffs pin root, with a safe `/sys/fs/bpf` fallback.
6. Raise `RLIMIT_MEMLOCK`, set `HONK_SKIP_CGROUP`, and start `honk-core`.
7. Wait for the native API before reporting startup success.
8. Clean up stale datapath links, BPF mounts, processes and locks on stop/failure.

Android Private DNS is not saved, changed or restored. The module keeps the user's
`config.dae`, node/group definitions, subscriptions and Honk data when upgraded.

## Network behaviour

- Cellular-only is enabled by default.
- Wi-Fi is not selected as WAN while cellular-only is enabled.
- If the cellular default route disappears, Honk stops but the watcher stays alive.
- Interface changes require two stable observations (about 5 seconds apart by default).
- Disabling cellular-only follows Android's selected default network and can proxy Wi-Fi.
- IPv6 proxy disabled means IPv6 is routed direct; it does not turn off IPv6 in Android.

## Validation notes

CI validates shell syntax, WebUI JavaScript, package contents and source patch anchors.
A successful build still does not prove on-device eBPF attachment or end-to-end traffic.
After installing, check `honk-ctl status`, `honk-ctl diag` and Honk logs, then test
IPv4 TCP/UDP, IPv6 TCP/UDP and WebRTC separately.
