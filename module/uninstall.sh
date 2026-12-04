#!/system/bin/sh
BASE="/data/adb/honk-android"
CTL="$BASE/scripts/honk-ctl"
if [ -x "$CTL" ]; then
    "$CTL" stop >/dev/null 2>&1
fi
# Remove only this module's PATH wrappers; preserve user config and node data.
for dir in /data/adb/ksu/bin /data/adb/ap/bin /data/adb/magisk; do
    [ -d "$dir" ] && rm -f "$dir/honk-ctl"
done
# Preserve user config, subscriptions, node database and logs.
exit 0
