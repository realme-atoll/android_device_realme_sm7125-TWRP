#!/system/bin/sh

# This script is needed to automatically set props for unified devices.

load_RMX2061()
{
    resetprop "ro.product.model" "realme 6 Pro"
    resetprop "ro.product.name" "RMX2061"
    resetprop "ro.build.product" "RMX2061"
    resetprop "ro.product.device" "RMX2061"
    resetprop "ro.product.product.device" "RMX2061"
    resetprop "ro.vendor.product.device" "RMX2061"
    resetprop "ro.product.vendor.device" "RMX2061"
    resetprop "ro.product.system.device" "RMX2061"
    resetprop "ro.product.system_ext.device" "RMX2061"
    resetprop "ro.product.odm.device" "RMX2061"
    echo "I:unified-script: realme 6 Pro detected - using RMX2061 props" >> $LOGF
}

load_RMX2170()
{
    resetprop "ro.product.model" "realme 7 Pro"
    resetprop "ro.product.name" "RMX2170"
    resetprop "ro.build.product" "RMX2170"
    resetprop "ro.product.device" "RMX2170"
    resetprop "ro.product.product.device" "RMX2170"
    resetprop "ro.vendor.product.device" "RMX2170"
    resetprop "ro.product.vendor.device" "RMX2170"
    resetprop "ro.product.system.device" "RMX2170"
    resetprop "ro.product.system_ext.device" "RMX2170"
    resetprop "ro.product.odm.device" "RMX2170"
    echo "I:unified-script: realme 7 Pro detected - using RMX2170 props" >> $LOGF
}

load_RMX3081()
{
    resetprop "ro.product.model" "realme 8 Pro"
    resetprop "ro.product.name" "RMX3081"
    resetprop "ro.build.product" "RMX3081"
    resetprop "ro.product.device" "RMX3081"
    resetprop "ro.product.product.device" "RMX3081"
    resetprop "ro.vendor.product.device" "RMX3081"
    resetprop "ro.product.vendor.device" "RMX3081"
    resetprop "ro.product.system.device" "RMX3081"
    resetprop "ro.product.system_ext.device" "RMX3081"
    resetprop "ro.product.odm.device" "RMX3081"
    echo "I:unified-script: realme 8 Pro detected - using RMX3081 props" >> $LOGF
}

local LOGF=/tmp/recovery.log;
project=$(cat /proc/oppoVersion/prjName);

resetprop "ro.separate.soft" $project;

case $project in
    "20711")
        load_RMX3081
        ;;
    "206B1")
        load_RMX2170
        ;;
    "19721")
        load_RMX2061
        ;;
     *)
        echo "E:unified-script: unsupported project:" $project >> $LOGF;
        ;;
esac

link_linux_dir()
{
    local target="$1"
    local path="$2"

    if [ -L "$path" ] && [ "$(readlink "$path" 2>/dev/null)" = "$target" ]; then
        return 0
    fi

    # Unmount stale empty bind-mount (e.g. /data/media//deleted) or a Linux
    # /sdcard bind-mount so it doesn't hide Linux home or trap userdata.
    if grep -q "[[:space:]]${path}[[:space:]]" /proc/mounts; then
        if [ -z "$(ls -A "$path" 2>/dev/null)" ]; then
            umount -l "$path" 2>/dev/null || true
        elif [ "$path" = "/sdcard" ] && [ ! -d /data/media/0 ]; then
            umount "$path" 2>/dev/null || return 0
        fi
    fi
    if [ -L "$path" ] || [ ! -e "$path" ]; then
        rm -f "$path"
        ln -s "$target" "$path"
    elif [ -d "$path" ] && [ -z "$(ls -A "$path" 2>/dev/null)" ] && ! grep -q "[[:space:]]${path}[[:space:]]" /proc/mounts; then
        rmdir "$path" 2>/dev/null && ln -s "$target" "$path"
    fi
}

find_linux_home()
{
    for cand in /data/user-data/phablet /data/home/defaultuser /data/home/nemo /data/home; do
        if [ -d "$cand" ]; then
            echo "$cand"
            return 0
        fi
    done
    return 1
}

# Expose Linux OS userdata (Ubuntu Touch / Sailfish / Droidian) in recovery
# via symlinks only (no bind-mount on /data/media, which traps /dev/block/sda12
# on /sdcard during Format Data / Change FS) without interfering with Android
# /data/media FBE layouts.
setup_linux_home()
{
    local linux_home=""
    for i in $(seq 1 150); do
        grep -q ' /data ' /proc/mounts && break
        sleep 0.2
    done
    [ -d /data/media/0 ] && return 0

    # Wait briefly for OrangeFox/TWRP to finish its internal Symlink_Mount_Point
    # bind mount (/data/media -> /sdcard) before we replace /sdcard with a symlink;
    # otherwise the bind mount dereferences a symlinked /data/media and traps sda12.
    # Skip the wait immediately on Linux OS when /data/media is absent or already a symlink.
    for i in $(seq 1 50); do
        if grep -q '[[:space:]]/sdcard[[:space:]]' /proc/mounts || [ -L /sdcard ]; then
            break
        fi
        if { [ ! -e /data/media ] || [ -L /data/media ]; } && find_linux_home >/dev/null; then
            break
        fi
        sleep 0.2
    done
    [ -d /data/media/0 ] && return 0

    linux_home="$(find_linux_home)" || return 0
    ln -sfn "$linux_home" /linux_home
    link_linux_dir "$linux_home" /sdcard
    link_linux_dir "$linux_home" /data/media
    echo "I:unified-script: linked /linux_home, /sdcard, /data/media -> $linux_home" >> $LOGF
}

setup_linux_home &

exit 0
