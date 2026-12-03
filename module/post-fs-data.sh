
#!/system/bin/sh

BASE="/data/adb/honk-android"

mkdir -p "$BASE"
mkdir -p "$BASE/data"
mkdir -p "$BASE/log"

chmod 0700 "$BASE"
chmod 0700 "$BASE/data"
chmod 0700 "$BASE/log"

# Do not overwrite user configuration.
if [ ! -s "$BASE/config.dae" ]; then
    MODDIR="${0%/*}"

    if [ -f "$MODDIR/config/config.dae" ]; then
        cp "$MODDIR/config/config.dae" "$BASE/config.dae"
        chmod 0600 "$BASE/config.dae"
    fi
fi
