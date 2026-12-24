#!/system/bin/sh
# Dynamic version-binding prop loader for RM6785 (non-A/B dynamic partitions, Trustonic KM4).
# Reads ONLY the three runtime properties that android.hardware.keymaster@4.0-service.trustonic
# actually consumes, strictly validated to match its parser:
#   - ro.build.version.release        (major[.minor[.patch]], each 0..99)
#   - ro.build.version.security_patch (YYYY-MM or YYYY-MM-DD -> passed as YYYYMM)
#   - ro.vendor.build.security_patch  (YYYY-MM or YYYY-MM-DD -> passed as YYYYMMDD)
# Runs synchronously in `on post-fs` via init `exec` BEFORE recovery/hwservicemanager/keymaster.
# Fails safely: leaves props untouched if /system or /vendor cannot be mounted or fail validation.

export PATH="/system/bin:/sbin"
export LD_LIBRARY_PATH="/system/lib64:/vendor/lib64:/vendor/lib64/hw"

LOG="/tmp/prepdecrypt.log"
SYS_MNT="/tmp/prepdecrypt_sys"
VEN_MNT="/tmp/prepdecrypt_ven"
SUPER="/dev/block/by-name/super"
MAPPED_SYS=0
MAPPED_VEN=0

log() {
    echo "prepdecrypt: $*" >> "$LOG"
}

get_prop_from_file() {
    file="$1"
    key="$2"
    [ -f "$file" ] || return 0
    grep -m1 "^${key}=" "$file" | cut -d'=' -f2- | tr -d '\r'
}

valid_os_ver() {
    printf '%s' "$1" | grep -Eq '^[0-9]{1,2}(\.[0-9]{1,2}){0,2}$'
}

valid_patch() {
    printf '%s' "$1" | grep -Eq '^[0-9]{4}-(0[1-9]|1[0-2])(-(0[1-9]|[12][0-9]|3[01]))?$'
}

cleanup() {
    umount "$SYS_MNT" 2>/dev/null
    umount "$VEN_MNT" 2>/dev/null
    rmdir "$SYS_MNT" "$VEN_MNT" 2>/dev/null
    # Unmap only partitions we mapped so recovery Setup_Super_Devices() and fastbootd stay clean
    if [ "$MAPPED_SYS" = "1" ]; then
        /system/bin/lptools unmap system >> "$LOG" 2>&1 || log "WARN: failed to unmap system"
    fi
    if [ "$MAPPED_VEN" = "1" ]; then
        /system/bin/lptools unmap vendor >> "$LOG" 2>&1 || log "WARN: failed to unmap vendor"
    fi
}

trap cleanup EXIT

: > "$LOG"
log "starting (defaults: release='$(getprop ro.build.version.release)' patch='$(getprop ro.build.version.security_patch)' vendor_patch='$(getprop ro.vendor.build.security_patch)')"

# Bounded wait for super symlink (ueventd creates it in early-init)
i=0
while [ ! -e "$SUPER" ] && [ "$i" -lt 30 ]; do
    usleep 100000
    i=$((i + 1))
done
if [ ! -e "$SUPER" ]; then
    log "WARN: $SUPER not present after waiting, leaving defaults untouched"
    exit 0
fi

# Bounded wait for /dev/device-mapper
i=0
while [ ! -e /dev/device-mapper ] && [ "$i" -lt 20 ]; do
    usleep 100000
    i=$((i + 1))
done
if [ ! -e /dev/device-mapper ]; then
    log "WARN: /dev/device-mapper not present after waiting, leaving defaults untouched"
    exit 0
fi

# Map system & vendor only if not already mapped (lptools map has a 10s internal timeout)
if [ ! -e /dev/block/mapper/system ]; then
    if /system/bin/lptools map system >> "$LOG" 2>&1; then
        MAPPED_SYS=1
    else
        log "WARN: lptools map system failed"
    fi
fi
if [ ! -e /dev/block/mapper/vendor ]; then
    if /system/bin/lptools map vendor >> "$LOG" 2>&1; then
        MAPPED_VEN=1
    else
        log "WARN: lptools map vendor failed"
    fi
fi

mount_ro() {
    dev="$1"
    mnt="$2"
    [ -e "$dev" ] || return 1
    mkdir -p "$mnt"
    timeout 10 mount -t ext4 -o ro "$dev" "$mnt" 2>/dev/null && return 0
    timeout 10 mount -t erofs -o ro "$dev" "$mnt" 2>/dev/null && return 0
    return 1
}

if mount_ro /dev/block/mapper/system "$SYS_MNT"; then
    OS_VER=""
    OS_PATCH=""
    for propfile in "$SYS_MNT/system/build.prop" "$SYS_MNT/build.prop"; do
        [ -f "$propfile" ] || continue
        [ -z "$OS_VER" ] && OS_VER="$(get_prop_from_file "$propfile" "ro.build.version.release")"
        [ -z "$OS_VER" ] && OS_VER="$(get_prop_from_file "$propfile" "ro.system.build.version.release")"
        [ -z "$OS_PATCH" ] && OS_PATCH="$(get_prop_from_file "$propfile" "ro.build.version.security_patch")"
        [ -z "$OS_PATCH" ] && OS_PATCH="$(get_prop_from_file "$propfile" "ro.system.build.security_patch")"
    done
    log "system read: release='$OS_VER' patch='$OS_PATCH'"

    if [ -n "$OS_VER" ]; then
        if valid_os_ver "$OS_VER"; then
            /system/bin/resetprop ro.build.version.release "$OS_VER" >> "$LOG" 2>&1
        else
            log "WARN: invalid release format '$OS_VER', leaving default"
        fi
    fi

    if [ -n "$OS_PATCH" ]; then
        if valid_patch "$OS_PATCH"; then
            /system/bin/resetprop ro.build.version.security_patch "$OS_PATCH" >> "$LOG" 2>&1
        else
            log "WARN: invalid os patch format '$OS_PATCH', leaving default"
        fi
    fi
else
    log "WARN: failed to mount /dev/block/mapper/system, leaving OS props untouched"
fi

if mount_ro /dev/block/mapper/vendor "$VEN_MNT"; then
    VEN_PATCH="$(get_prop_from_file "$VEN_MNT/build.prop" "ro.vendor.build.security_patch")"
    log "vendor read: patch='$VEN_PATCH'"

    if [ -n "$VEN_PATCH" ]; then
        if valid_patch "$VEN_PATCH"; then
            /system/bin/resetprop ro.vendor.build.security_patch "$VEN_PATCH" >> "$LOG" 2>&1
        else
            log "WARN: invalid vendor patch format '$VEN_PATCH', leaving default"
        fi
    else
        # Vendor mounted cleanly and genuinely omits ro.vendor.build.security_patch.
        # Delete the default so Trustonic KM4 runs its native fallback to os_patchlevel.
        log "vendor prop absent; deleting ro.vendor.build.security_patch for native KM4 fallback"
        /system/bin/resetprop --delete ro.vendor.build.security_patch >> "$LOG" 2>&1
    fi
else
    log "WARN: failed to mount /dev/block/mapper/vendor, leaving vendor patch prop untouched"
fi

log "final: release='$(getprop ro.build.version.release)' patch='$(getprop ro.build.version.security_patch)' vendor_patch='$(getprop ro.vendor.build.security_patch)'"
exit 0
