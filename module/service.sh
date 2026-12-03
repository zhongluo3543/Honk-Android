
#!/system/bin/sh

MODDIR="${0%/*}"

BASE="/data/adb/honk-android"
BIN="$MODDIR/bin/honk-core"
CONFIG="$BASE/config.dae"
LOGDIR="$BASE/log"
LOG="$LOGDIR/service.log"
PIDFILE="$BASE/honk.pid"
WATCHPID="$BASE/watcher.pid"

INTERVAL=5
STABLE_COUNT=2

mkdir -p "$BASE" "$BASE/data" "$LOGDIR"

chmod 0700 "$BASE" "$BASE/data" "$LOGDIR"

log() {
    echo "$(date '+%F %T') $*" >> "$LOG"
}

valid_pid() {
    case "$1" in
        ''|*[!0-9]*) return 1 ;;
        *) return 0 ;;
    esac
}

core_running() {
    [ -f "$PIDFILE" ] || return 1

    pid="$(cat "$PIDFILE" 2>/dev/null)"

    valid_pid "$pid" || return 1

    kill -0 "$pid" 2>/dev/null
}

stop_core() {
    if [ -f "$PIDFILE" ]; then
        pid="$(cat "$PIDFILE" 2>/dev/null)"

        if valid_pid "$pid"; then
            kill -TERM "$pid" 2>/dev/null

            count=0
            while [ "$count" -lt 10 ]; do
                kill -0 "$pid" 2>/dev/null || break
                sleep 1
                count=$((count + 1))
            done

            if kill -0 "$pid" 2>/dev/null; then
                kill -KILL "$pid" 2>/dev/null
            fi
        fi

        rm -f "$PIDFILE"
    fi
}

get_route_metric() {
    route="$1"

    metric="$(echo "$route" | awk '
    {
        for (i=1; i<=NF; i++) {
            if ($i == "metric" && i < NF) {
                print $(i+1)
                exit
            }
        }
    }')"

    case "$metric" in
        ''|*[!0-9]*) echo 999999 ;;
        *) echo "$metric" ;;
    esac
}

get_cellular_if() {
    best_if=""
    best_metric=999999

    for family in 4 6; do
        routes="$(ip -"$family" route show table all default 2>/dev/null)"

        echo "$routes" | while IFS= read -r route; do
            iface="$(echo "$route" | awk '
            {
                for (i=1; i<=NF; i++) {
                    if ($i == "dev" && i < NF) {
                        print $(i+1)
                        exit
                    }
                }
            }')"

            case "$iface" in
                rmnet_data[0-9]*|ccmni[0-9]*)
                    metric="$(get_route_metric "$route")"
                    echo "$metric $iface"
                    ;;
            esac
        done
    done | sort -n | while read -r metric iface; do
        [ -n "$iface" ] || continue

        if ip link show dev "$iface" >/dev/null 2>&1; then
            echo "$iface"
            break
        fi
    done | head -n 1
}

set_wan_interface() {
    iface="$1"

    [ -n "$iface" ] || return 1
    [ -f "$CONFIG" ] || return 1

    current="$(awk '
    /^global[[:space:]]*\{/ { in_global=1 }
    in_global && /wan_interface:/ {
        gsub(/[[:space:]'\'']/, "", $2)
        print $2
        exit
    }
    in_global && /^\}/ { in_global=0 }
    ' "$CONFIG")"

    if [ "$current" = "$iface" ]; then
        return 0
    fi

    tmp="$CONFIG.tmp"

    awk -v iface="$iface" '
    /^global[[:space:]]*\{/ { in_global=1 }
    in_global && /wan_interface:/ {
        sub(/wan_interface:.*/, "wan_interface: \047" iface "\047")
    }
    in_global && /^\}/ { in_global=0 }
    { print }
    ' "$CONFIG" > "$tmp" || return 1

    [ -s "$tmp" ] || return 1

    cat "$tmp" > "$CONFIG"
    rm -f "$tmp"

    chmod 0600 "$CONFIG"

    log "WAN interface updated: $current -> $iface"
    return 0
}

start_core() {
    [ -x "$BIN" ] || {
        log "ERROR: honk-core binary missing"
        return 1
    }

    [ -s "$CONFIG" ] || {
        log "ERROR: configuration missing"
        return 1
    }

    stop_core

    log "Starting Honk..."

    "$BIN" --config "$CONFIG" >> "$LOGDIR/honk.log" 2>&1 &
    pid=$!

    echo "$pid" > "$PIDFILE"

    sleep 3

    if kill -0 "$pid" 2>/dev/null; then
        log "Honk process started: PID=$pid"
        return 0
    fi

    rm -f "$PIDFILE"
    log "ERROR: Honk exited during startup"

    return 1
}

restart_core() {
    stop_core
    sleep 1
    start_core
}

wait_boot() {
    count=0

    while [ "$count" -lt 180 ]; do
        boot="$(getprop sys.boot_completed)"

        [ "$boot" = "1" ] && return 0

        sleep 2
        count=$((count + 1))
    done

    return 1
}

watch_loop() {
    echo "$$" > "$WATCHPID"

    log "Cellular watcher started"

    current=""
    candidate=""
    stable=0

    while true; do
        iface="$(get_cellular_if)"

        if [ -z "$iface" ]; then
            if [ -n "$current" ]; then
                log "No cellular default route; stopping Honk"
                stop_core
                current=""
            fi

            sleep "$INTERVAL"
            continue
        fi

        if [ "$iface" != "$candidate" ]; then
            candidate="$iface"
            stable=1
        else
            stable=$((stable + 1))
        fi

        if [ "$stable" -lt "$STABLE_COUNT" ]; then
            sleep "$INTERVAL"
            continue
        fi

        if [ "$iface" != "$current" ]; then
            log "Cellular interface detected: $iface"

            stop_core

            if set_wan_interface "$iface"; then
                if start_core; then
                    current="$iface"
                else
                    current=""
                fi
            else
                log "ERROR: failed to update WAN interface"
                current=""
            fi
        elif ! core_running; then
            log "Honk process stopped unexpectedly; restarting"
            start_core
        fi

        sleep "$INTERVAL"
    done
}

case "${1:-service}" in
    service)
        wait_boot
        sleep 5
        watch_loop
        ;;
    stop)
        stop_core
        ;;
    restart)
        restart_core
        ;;
    status)
        echo "===== HONK ANDROID ====="
        echo "Config: $CONFIG"
        echo "Binary: $BIN"
        echo "Cellular WAN: $(get_cellular_if)"
        echo "Private DNS: not managed by this module"

        if core_running; then
            echo "Honk: running"
            echo "PID: $(cat "$PIDFILE")"
        else
            echo "Honk: stopped"
        fi
        ;;
    *)
        echo "Usage: service.sh {service|stop|restart|status}"
        exit 1
        ;;
esac
