
#!/system/bin/sh

SKIPUNZIP=0

ui_print "***************************************"
ui_print "       Honk Android Edition"
ui_print "***************************************"

ARCH="$(getprop ro.product.cpu.abi)"
ANDROID="$(getprop ro.build.version.release)"
KERNEL="$(uname -r)"

case "$ARCH" in
    arm64-v8a)
        ;;
    *)
        abort "This module requires arm64-v8a."
        ;;
esac

case "$KERNEL" in
    6.12.*)
        ;;
    *)
        ui_print "WARNING: Kernel is not 6.12.x."
        ui_print "Detected: $KERNEL"
        ;;
esac

BASE="/data/adb/honk-android"
CONFIG="$BASE/config.dae"

ui_print "Device ABI: $ARCH"
ui_print "Android: $ANDROID"
ui_print "Kernel: $KERNEL"

mkdir -p "$BASE"
mkdir -p "$BASE/data"
mkdir -p "$BASE/log"

# Preserve existing user configuration.
if [ ! -s "$CONFIG" ]; then
    if [ -f "$MODPATH/config/config.dae" ]; then
        cp "$MODPATH/config/config.dae" "$CONFIG"
    else
        abort "Default config.dae is missing."
    fi
fi

chmod 0700 "$BASE"
chmod 0700 "$BASE/data"
chmod 0700 "$BASE/log"
chmod 0600 "$CONFIG"

if [ ! -x "$MODPATH/bin/honk-core" ]; then
    abort "honk-core binary is missing."
fi

chmod 0755 "$MODPATH/bin/honk-core"

ui_print "Honk binary found."
ui_print "Persistent configuration preserved."
ui_print "Doona will listen on 127.0.0.1:9527."
ui_print "Private DNS will not be modified."
ui_print "Installation preparation complete."
