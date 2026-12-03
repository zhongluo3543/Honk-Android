
#!/system/bin/sh

BASE="/data/adb/honk-android"

if [ -f "$BASE/honk.pid" ]; then
    pid="$(cat "$BASE/honk.pid" 2>/dev/null)"

    case "$pid" in
        ''|*[!0-9]*) ;;
        *) kill -TERM "$pid" 2>/dev/null ;;
    esac
fi

if [ -f "$BASE/watcher.pid" ]; then
    pid="$(cat "$BASE/watcher.pid" 2>/dev/null)"

    case "$pid" in
        ''|*[!0-9]*) ;;
        *) kill -TERM "$pid" 2>/dev/null ;;
    esac
fi

rm -f "$BASE/honk.pid"
rm -f "$BASE/watcher.pid"

# Keep user configuration and persistent data.
# Do not modify Android Private DNS.
