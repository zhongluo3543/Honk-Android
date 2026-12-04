#!/system/bin/sh
HONK_MODDIR="${HONK_MODDIR:-$(CDPATH= cd -- "$(dirname -- "$0")/.." 2>/dev/null && pwd)}"
HONK_BASE="/data/adb/honk-android"
HONK_SERVICE="$HONK_MODDIR/service.sh"
HONK_LOGDIR="$HONK_BASE/log"
