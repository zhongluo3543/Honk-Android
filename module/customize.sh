#!/system/bin/sh
SKIPUNZIP=0
ASH_STANDALONE=1
umask 0077

ui_print "***************************************"
ui_print "       Honk Android Edition"
ui_print "***************************************"

ARCH="$(getprop ro.product.cpu.abi)"
[ "$ARCH" = "arm64-v8a" ] || abort "This module requires arm64-v8a."

BASE="/data/adb/honk-android"
mkdir -p "$BASE/bin" "$BASE/run" "$BASE/state" "$BASE/bpf" "$BASE/scripts" "$BASE/data" "$BASE/log"

# Preserve an intentional manual stop across upgrades, then stop old runtimes.
WAS_STOPPED=0
[ -f "$BASE/run/stopped" ] && WAS_STOPPED=1
[ -f "$BASE/manual-stop" ] && WAS_STOPPED=1
if [ -x "$BASE/scripts/honk-ctl" ]; then
    "$BASE/scripts/honk-ctl" stop >/dev/null 2>&1
fi
for pidfile in "$BASE/honk.pid" "$BASE/watcher.pid"; do
    [ -s "$pidfile" ] || continue
    oldpid="$(cat "$pidfile" 2>/dev/null)"
    case "$oldpid" in ''|*[!0-9]*) ;; *) kill -TERM "$oldpid" 2>/dev/null ;; esac
done

for f in common.sh preflight.sh honk-ctl; do
    [ -s "$MODPATH/scripts/$f" ] || abort "Missing runtime helper: $MODPATH/scripts/$f"
    cp -f "$MODPATH/scripts/$f" "$BASE/scripts/$f" || abort "Cannot install $f"
done
chmod 0755 "$BASE/scripts/common.sh" "$BASE/scripts/preflight.sh" "$BASE/scripts/honk-ctl"

# Preserve existing Doona configuration and node/subscription data on upgrades.
if [ ! -s "$BASE/config.dae" ]; then
    [ -s "$MODPATH/config/config.dae" ] || abort "Default config/config.dae missing from package"
    cp -f "$MODPATH/config/config.dae" "$BASE/config.dae" || abort "Cannot install default config"
fi
if [ ! -s "$BASE/honk.conf" ]; then
    [ -s "$MODPATH/honk.conf" ] || abort "Default honk.conf missing from package"
    cp -f "$MODPATH/honk.conf" "$BASE/honk.conf" || abort "Cannot install default honk.conf"
fi

# Keep binary and runtime outside the module overlay.
if [ -s "$MODPATH/bin/honk-core" ]; then
    cp -f "$MODPATH/bin/honk-core" "$BASE/bin/honk-core" || abort "Cannot install honk-core"
elif [ ! -s "$BASE/bin/honk-core" ]; then
    abort "honk-core binary missing from package and persistent storage"
fi
chmod 0755 "$BASE/bin/honk-core"
chmod 0700 "$BASE" "$BASE/run" "$BASE/state" "$BASE/bpf" "$BASE/data" "$BASE/log"
chmod 0600 "$BASE/config.dae" "$BASE/honk.conf"
rm -f "$BASE/honk.pid" "$BASE/watcher.pid" "$BASE/manual-stop"
if [ "$WAS_STOPPED" = "1" ]; then
    : > "$BASE/run/stopped"
else
    rm -f "$BASE/run/stopped"
fi

# Explicitly repair executable bits; some root managers ignore ZIP modes.
set_perm_recursive "$MODPATH" 0 0 0755 0644 2>/dev/null
set_perm_recursive "$BASE" 0 0 0755 0600 2>/dev/null
chmod 0700 "$BASE" "$BASE/run" "$BASE/state" "$BASE/bpf" "$BASE/data" "$BASE/log"
chmod 0600 "$BASE/config.dae" "$BASE/honk.conf"
chmod 0755 "$BASE/scripts/"* "$BASE/bin/honk-core"
# Add a small root-manager PATH wrapper for terminal use.
for dir in /data/adb/ksu/bin /data/adb/ap/bin /data/adb/magisk; do
    [ -d "$dir" ] || continue
    printf '#!/system/bin/sh\nexec /data/adb/honk-android/scripts/honk-ctl "$@"\n' > "$dir/honk-ctl" 2>/dev/null || continue
    chmod 0755 "$dir/honk-ctl" 2>/dev/null
done
chmod 0755 "$MODPATH/service.sh" "$MODPATH/action.sh" "$MODPATH/post-fs-data.sh" "$MODPATH/uninstall.sh"

ui_print "Runtime installed: $BASE"
ui_print "IPv6 proxy: enabled by default"
ui_print "Cellular-only: enabled by default (Wi-Fi direct)"
ui_print "Private DNS: never modified"
ui_print "Existing config and node data preserved."
