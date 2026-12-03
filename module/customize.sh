#!/system/bin/sh
SKIPUNZIP=0

ui_print "***************************************"
ui_print "       Honk Android Edition"
ui_print "***************************************"

ARCH="$(getprop ro.product.cpu.abi)"
ANDROID="$(getprop ro.build.version.release)"
KERNEL="$(uname -r)"

case "$ARCH" in
  arm64-v8a) ;;
  *) abort "This package is built for arm64-v8a; detected: $ARCH" ;;
esac

case "$KERNEL" in
  6.12.*) ;;
  *) ui_print "WARNING: Honk requires Linux 6.12+. Detected: $KERNEL" ;;
esac

ui_print "Device ABI: $ARCH"
ui_print "Android: $ANDROID"
ui_print "Kernel: $KERNEL"
ui_print "The runtime preflight will verify BTF, bpffs and cgroup v2."
