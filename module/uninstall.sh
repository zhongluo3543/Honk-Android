#!/system/bin/sh
BASE="/data/adb/honk-android"
CTL="$BASE/scripts/honk-ctl"
if [ -x "$CTL" ]; then
    "$CTL" stop >/dev/null 2>&1
fi
# Preserve user config, subscriptions, node database and logs.
exit 0
