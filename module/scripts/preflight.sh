#!/system/bin/sh
# Read-only diagnostics. This script never changes DNS, forwarding or SELinux.
MODDIR="${0%/*}"
MODDIR="$(CDPATH= cd -- "$MODDIR/.." 2>/dev/null && pwd)"
BASE="/data/adb/honk-android"
echo "Honk Android preflight"
echo "ABI: $(getprop ro.product.cpu.abi 2>/dev/null)"
echo "Android: $(getprop ro.build.version.release 2>/dev/null)"
echo "Kernel: $(uname -r)"
echo "SELinux: $(getenforce 2>/dev/null)"
echo "Private DNS: not managed by this module"
echo
echo "[IPv4 default routes]"
ip -4 route show table all default 2>/dev/null
echo "[IPv6 default routes]"
ip -6 route show table all default 2>/dev/null
echo "[Cellular candidates]"
ip -o link show 2>/dev/null | awk -F': ' '$2 ~ /^(rmnet_data[0-9]+|ccmni[0-9]+)$/ {print $2}'
echo "[Kernel BPF]"
if [ -r /proc/config.gz ]; then zcat /proc/config.gz 2>/dev/null | grep -E 'CONFIG_(BPF|BPF_SYSCALL|BPF_JIT|NET_CLS_BPF|NET_ACT_BPF|NET_SCH_INGRESS)=' || true; else echo 'Kernel config gzip unavailable'; fi
echo "[Module files]"
for f in "$MODDIR/bin/honk-core" "$BASE/config.dae"; do
  [ -e "$f" ] && ls -l "$f" || echo "MISSING: $f"
done
echo
"$MODDIR/service.sh" status
