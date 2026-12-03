# Honk-Android

Android ARM64 packaging/build scaffold based on the official
[`daeuniverse/honk`](https://github.com/daeuniverse/honk) source.

## Target profile

- Device target: OnePlus PLZ110, Android 17, arm64-v8a
- Reported kernel: 6.12.69-android16
- Root managers: KernelSU / Magisk module format
- UI: embedded Doona (`native-ui`)
- Network policy: hook only the active cellular `rmnet_data*` interface; Wi-Fi interfaces are not selected
- Private DNS: this module does not change Android Private DNS settings

## Build

1. Fork or create your own repository and upload the contents of this project.
2. Open **Actions** and enable GitHub Actions.
3. Run **Honk-Android build** manually. Select an upstream Honk ref (`main`, a tag, or commit SHA).
4. Download the `Honk-Android-arm64` artifact.
5. Verify it with `sha256sum -c Honk-Android-arm64.zip.sha256`.
6. Install the ZIP through KernelSU or Magisk's module installer, then reboot.
7. Open `http://127.0.0.1:9527/ui/` and create the Doona administrator password.

The workflow compiles the real eBPF feature; it does not use mock mode. It also embeds the upstream-pinned Doona and Doona Lite assets.

## Important compatibility gate

A successful cross-compile is **not** proof that the phone kernel can run Honk's datapath. Official Honk requires Linux 6.12+, BTF, bpffs, cgroup v2, cgroup BPF, TCX/`NET_XGRESS`, network namespaces and the other kernel capabilities listed in the upstream quick-start guide.

The supplied device diagnostics establish Linux 6.12.69 and BTF/BPF-related options, but do not yet establish every required option. Honk may refuse to attach hooks on this Android kernel. The service intentionally checks BTF, bpffs and cgroup v2 first; Honk itself remains responsible for validating hook attachment and the verifier. Do not treat a running UI as proof that traffic is intercepted.

Upstream kernel requirements:
https://github.com/daeuniverse/honk/blob/main/doc/zh/how-to-start.md

## Cellular-only behavior

The service polls Android policy-routing tables every five seconds and chooses a default-route interface named `rmnet_dataN` (or `ccmniN`). It rewrites only `global.wan_interface` and restarts Honk when that cellular interface changes. If no cellular default route exists, it stops Honk. It never selects `wlan*` as the WAN interface.

This is a first-pass route-table detector. Android vendor netd policies vary; validate it against `ip -o route show table all` on the target ROM. Some carrier/OEM configurations may expose a cellular network without a visible default route in that output; in that case the module will stay stopped rather than risk proxying Wi-Fi.

## Current limitations — do not mistake these for solved bugs

- This first scaffold packages upstream Honk; it does **not** yet contain an audited IPv6/UDP eBPF datapath patch. No claim is made that the prior IPv6 WebRTC leak is fixed.
- Android kernel hook compatibility is runtime-dependent. The exact PLZ110 kernel must pass Honk startup and real traffic tests.
- `nfqueue_enable: false` is intentional for a phone-originated WAN-only deployment and kernels without nftables NFQUEUE. It does not add LAN-forwarding interception.
- Doona starts with a direct fallback and no proxy nodes. Add/import your subscription in Doona before expecting proxy traffic.
- The module does not toggle Android Private DNS. Keep the system setting manually set to Off as requested.

## Diagnostics

After reboot:

```sh
su -c 'cat /data/adb/honk-android/log/honk.log'
su -c 'ip -o route show table all'
su -c 'cat /data/adb/honk-android/config.dae'
su -c 'mount | grep -E "bpf|cgroup2"'
su -c 'ls -l /sys/kernel/btf/vmlinux'
```

If Honk exits, inspect the full log for BTF, cgroup, TCX, verifier, namespace, or permission failures. Do not disable SELinux or bypass verifier errors as a workaround.

## License

Honk is GPL-3.0-only. This packaging project does not claim ownership of the upstream Honk source or Doona assets. Their respective notices/licenses must be preserved.
