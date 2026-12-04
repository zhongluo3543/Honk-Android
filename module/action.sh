#!/system/bin/sh
PATH=/system/bin:/system/xbin:/data/adb/ksu/bin:/data/adb/ap/bin:/data/adb/magisk:${PATH:-/system/bin}
export PATH
CTL="/data/adb/honk-android/scripts/honk-ctl"
[ -x "$CTL" ] || { echo "honk-ctl not found: $CTL"; exit 1; }
echo "== restart =="
"$CTL" restart
rc=$?
echo "== status =="
"$CTL" status
exit "$rc"
