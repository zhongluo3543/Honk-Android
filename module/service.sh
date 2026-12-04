#!/system/bin/sh
# KernelSU/Magisk late_start service: honk-ctl owns startup and recovery.
umask 0077
PATH=/system/bin:/system/xbin:/data/adb/ksu/bin:/data/adb/ap/bin:/data/adb/magisk:${PATH:-/system/bin}
export PATH
MODDIR=${0%/*}
export MODDIR
BASE="/data/adb/honk-android"
CTL="$BASE/scripts/honk-ctl"
[ -f "$MODDIR/disable" ] && exit 0
[ -x "$CTL" ] || exit 0
mkdir -p "$BASE/run" "$BASE/log"
(
    i=0
    while [ "$(getprop sys.boot_completed 2>/dev/null)" != "1" ] && [ "$i" -lt 180 ]; do
        sleep 2
        i=$((i+1))
    done
    # Watcher waits for a stable eligible WAN, then runs full preflight,
    # CA preparation, bpffs setup, honk startup and API readiness checks.
    if command -v nohup >/dev/null 2>&1; then
        nohup "$CTL" watch >> "$BASE/log/watch.log" 2>&1 &
    else
        "$CTL" watch >> "$BASE/log/watch.log" 2>&1 &
    fi
) &
