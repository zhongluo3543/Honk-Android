#!/system/bin/sh
MODDIR="${0%/*}"
exec "$MODDIR/scripts/honk-ctl" "${1:-restart}"
