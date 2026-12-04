#!/system/bin/sh
BASE="/data/adb/honk-android"
MODDIR="${0%/*}"
mkdir -p "$BASE" "$BASE/bin" "$BASE/run" "$BASE/state" "$BASE/bpf" "$BASE/scripts" "$BASE/data" "$BASE/log"
chmod 0700 "$BASE" "$BASE/run" "$BASE/state" "$BASE/bpf" "$BASE/data" "$BASE/log" 2>/dev/null
# First-boot recovery only; never overwrite user files.
if [ ! -s "$BASE/config.dae" ] && [ -s "$MODDIR/config/config.dae" ]; then
    cp -f "$MODDIR/config/config.dae" "$BASE/config.dae"
    chmod 0600 "$BASE/config.dae"
fi
if [ ! -s "$BASE/honk.conf" ] && [ -s "$MODDIR/honk.conf" ]; then
    cp -f "$MODDIR/honk.conf" "$BASE/honk.conf"
    chmod 0600 "$BASE/honk.conf"
fi
