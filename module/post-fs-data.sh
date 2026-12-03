#!/system/bin/sh
# Keep this stage intentionally minimal; network interfaces are not stable yet.
MODDIR="${0%/*}"
mkdir -p /data/adb/honk-android/data /data/adb/honk-android/log
chmod 0700 /data/adb/honk-android /data/adb/honk-android/data /data/adb/honk-android/log
