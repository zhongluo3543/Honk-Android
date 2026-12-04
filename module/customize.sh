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
ui_print "Module path: $MODPATH"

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

# Some module installers extract files without preserving executable bits.
# Check that the payload exists first, then set permissions explicitly.
CORE="$MODPATH/bin/honk-core"
if [ ! -f "$CORE" ]; then
    ui_print "ERROR: honk-core file is absent."
    ui_print "Expected: $CORE"
    ui_print "Module bin directory:"
    ls -la "$MODPATH/bin" 2>/dev/null
    abort "honk-core binary is missing from the module package."
fi

chmod 0755 "$CORE" || abort "Cannot set executable permission on honk-core."
if [ ! -x "$CORE" ]; then
    ui_print "ERROR: honk-core exists but is not executable."
    ls -l "$CORE" 2>/dev/null
    abort "Cannot execute honk-core."
fi

ui_print "Honk binary found and permissions fixed."
ui_print "Persistent configuration preserved."
ui_print "Doona will listen on 127.0.0.1:9527."
ui_print "Private DNS will not be modified."
ui_print "Installation preparation complete."
