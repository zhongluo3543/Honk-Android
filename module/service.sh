#!/system/bin/sh
# Cellular-only Honk supervisor. Wi-Fi interfaces are never selected.
MODDIR="${0%/*}"
BASE="/data/adb/honk-android"
BIN="$MODDIR/bin/honk-core"
CONFIG="$BASE/config.dae"
LOGDIR="$BASE/log"
LOG="$LOGDIR/service.log"
PIDFILE="$BASE/honk.pid"
WATCHPID="$BASE/watcher.pid"
MANUAL_STOP="$BASE/manual-stop"
INTERVAL=5
STABLE_COUNT=2

mkdir -p "$BASE" "$BASE/data" "$BASE/run" "$LOGDIR"
chmod 0700 "$BASE" "$BASE/data" "$BASE/run" "$LOGDIR"

log() { echo "$(date '+%F %T') $*" >> "$LOG"; }
valid_pid() { case "$1" in ''|*[!0-9]*) return 1;; *) return 0;; esac; }

core_running() {
    [ -s "$PIDFILE" ] || return 1
    p="$(cat "$PIDFILE" 2>/dev/null)"
    valid_pid "$p" && kill -0 "$p" 2>/dev/null
}

stop_core() {
    [ -s "$PIDFILE" ] || return 0
    p="$(cat "$PIDFILE" 2>/dev/null)"
    if valid_pid "$p"; then
        kill -TERM "$p" 2>/dev/null
        n=0
        while [ "$n" -lt 10 ] && kill -0 "$p" 2>/dev/null; do
            sleep 1
            n=$((n+1))
        done
        kill -0 "$p" 2>/dev/null && kill -KILL "$p" 2>/dev/null
    fi
    rm -f "$PIDFILE"
}

stop_watcher() {
    [ -s "$WATCHPID" ] || return 0
    p="$(cat "$WATCHPID" 2>/dev/null)"
    if valid_pid "$p" && [ "$p" != "$$" ]; then
        kill -TERM "$p" 2>/dev/null
        n=0
        while [ "$n" -lt 5 ] && kill -0 "$p" 2>/dev/null; do
            sleep 1
            n=$((n+1))
        done
    fi
    rm -f "$WATCHPID"
}

get_cellular_if() {
    {
        ip -4 route show table all default 2>/dev/null
        ip -6 route show table all default 2>/dev/null
    } | awk '
    {
        dev=""; metric=0
        for (i=1; i<=NF; i++) {
            if ($i=="dev" && i<NF) dev=$(i+1)
            if ($i=="metric" && i<NF) metric=$(i+1)
        }
        if (dev ~ /^(rmnet_data[0-9]+|ccmni[0-9]+)$/) print metric,dev
    }' | sort -n | while read metric iface; do
        [ -n "$iface" ] || continue
        ip link show dev "$iface" >/dev/null 2>&1 || continue
        echo "$iface"
        break
    done | head -n 1
}

set_wan_interface() {
    iface="$1"
    [ -n "$iface" ] && [ -s "$CONFIG" ] || return 1
    current="$(awk '
      /^global[[:space:]]*\{/ { g=1; next }
      g && /wan_interface[[:space:]]*:/ {
        sub(/^.*wan_interface[[:space:]]*:[[:space:]]*/, "")
        gsub(/[ '\''"[:space:]]/, "")
        print; exit
      }
      g && /^\}/ { g=0 }
    ' "$CONFIG")"
    [ "$current" = "$iface" ] && return 0
    tmp="$CONFIG.tmp.$$"
    awk -v iface="$iface" '
      /^global[[:space:]]*\{/ { g=1 }
      g && /wan_interface[[:space:]]*:/ { sub(/wan_interface[[:space:]]*:.*/, "wan_interface: \047" iface "\047") }
      g && /^\}/ { g=0 }
      { print }
    ' "$CONFIG" > "$tmp" || { rm -f "$tmp"; return 1; }
    [ -s "$tmp" ] || { rm -f "$tmp"; return 1; }
    chmod 0600 "$tmp"
    mv "$tmp" "$CONFIG" || return 1
    log "WAN interface updated: ${current:-unset} -> $iface"
}

start_core() {
    [ -x "$BIN" ] || { log "ERROR: honk-core binary missing: $BIN"; return 1; }
    [ -s "$CONFIG" ] || { log "ERROR: config missing: $CONFIG"; return 1; }
    stop_core
    "$BIN" --config "$CONFIG" >> "$LOGDIR/honk.log" 2>&1 &
    p=$!
    echo "$p" > "$PIDFILE"
    sleep 3
    if kill -0 "$p" 2>/dev/null; then
        log "Honk started pid=$p"
        return 0
    fi
    rm -f "$PIDFILE"
    log "ERROR: Honk exited during startup"
    return 1
}

wait_boot() {
    n=0
    while [ "$n" -lt 180 ]; do
        [ "$(getprop sys.boot_completed 2>/dev/null)" = "1" ] && return 0
        sleep 2
        n=$((n+1))
    done
    return 1
}

watch_loop() {
    echo "$$" > "$WATCHPID"
    trap 'rm -f "$WATCHPID"; exit 0' TERM INT
    log "Cellular watcher started"
    current=""
    candidate=""
    stable=0
    while [ ! -f "$MANUAL_STOP" ]; do
        iface="$(get_cellular_if)"
        if [ -z "$iface" ]; then
            if [ -n "$current" ] || core_running; then
                log "No cellular default route; stopping Honk"
                stop_core
            fi
            current=""
            candidate=""
            stable=0
            sleep "$INTERVAL"
            continue
        fi
        if [ "$iface" = "$candidate" ]; then
            stable=$((stable+1))
        else
            candidate="$iface"
            stable=1
        fi
        if [ "$stable" -ge "$STABLE_COUNT" ]; then
            if [ "$iface" != "$current" ]; then
                log "Stable cellular WAN detected: $iface"
                if set_wan_interface "$iface" && start_core; then
                    current="$iface"
                else
                    current=""
                fi
            elif ! core_running; then
                log "Honk stopped unexpectedly; restarting"
                start_core || true
            fi
        fi
        sleep "$INTERVAL"
    done
    stop_core
    rm -f "$WATCHPID"
    log "Cellular watcher stopped"
}

start_watcher() {
    [ -x "$MODDIR/service.sh" ] || return 1
    if [ -s "$WATCHPID" ]; then
        p="$(cat "$WATCHPID" 2>/dev/null)"
        if valid_pid "$p" && kill -0 "$p" 2>/dev/null; then
            return 0
        fi
    fi
    rm -f "$MANUAL_STOP"
    nohup "$MODDIR/service.sh" watcher >/dev/null 2>&1 &
    echo "$!" > "$WATCHPID"
    log "Watcher launch requested pid=$!"
}

case "${1:-boot}" in
    boot)
        wait_boot || log "WARNING: boot completion timeout"
        sleep 3
        [ -f "$MANUAL_STOP" ] || start_watcher
        ;;
    watcher) watch_loop ;;
    start)
        rm -f "$MANUAL_STOP"
        start_watcher
        ;;
    stop)
        : > "$MANUAL_STOP"
        stop_watcher
        stop_core
        log "Honk manually stopped"
        ;;
    restart)
        rm -f "$MANUAL_STOP"
        stop_watcher
        stop_core
        start_watcher
        ;;
    status)
        echo "Honk Android"
        echo "Cellular interface: $(get_cellular_if)"
        echo "Wi-Fi: direct (not eligible as WAN)"
        echo "Private DNS: not managed"
        if core_running; then echo "Honk: running (PID $(cat "$PIDFILE"))"; else echo "Honk: stopped"; fi
        if [ -s "$WATCHPID" ] && kill -0 "$(cat "$WATCHPID")" 2>/dev/null; then echo "Watcher: running"; else echo "Watcher: stopped"; fi
        echo "Config: $CONFIG"
        echo "Logs: $LOGDIR"
        ;;
    log) tail -n "${2:-80}" "$LOGDIR/honk.log" "$LOG" 2>/dev/null ;;
    diag)
        echo "=== interfaces ==="; ip -brief link 2>/dev/null
        echo "=== IPv4 defaults ==="; ip -4 route show table all default 2>/dev/null
        echo "=== IPv6 defaults ==="; ip -6 route show table all default 2>/dev/null
        echo "=== status ==="; "$MODDIR/service.sh" status
        ;;
    *) echo "Usage: service.sh {boot|watcher|start|stop|restart|status|log|diag}"; exit 2 ;;
esac
