#!/system/bin/sh
BASE="/data/adb/honk-android"
if [ -f "$BASE/honk.pid" ]; then
  pid="$(cat "$BASE/honk.pid" 2>/dev/null)"
  case "$pid" in
    ''|*[!0-9]*) ;;
    *) kill "$pid" 2>/dev/null ;;
  esac
fi
rm -f "$BASE/honk.pid"
# Keep user configuration and Honk state in /data/adb/honk-android.
