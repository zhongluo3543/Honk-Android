
#!/system/bin/sh

MODDIR="${0%/*}"
SERVICE="$MODDIR/service.sh"

case "${1:-restart}" in
    restart)
        "$SERVICE" restart
        ;;
    stop)
        "$SERVICE" stop
        ;;
    status)
        "$SERVICE" status
        ;;
    *)
        echo "Usage: action.sh {restart|stop|status}"
        ;;
esac
