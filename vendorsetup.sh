FDEVICE="RM6785"

fox_get_target_device() {
local chkdev=$(echo "$BASH_SOURCE" | grep -w \"$FDEVICE\")
   if [ -n "$chkdev" ]; then
      FOX_BUILD_DEVICE="$FDEVICE"
   else
      chkdev=$(set | grep BASH_ARGV | grep -w \"$FDEVICE\")
      [ -n "$chkdev" ] && FOX_BUILD_DEVICE="$FDEVICE"
   fi
}

if [ -z "$1" -a -z "$FOX_BUILD_DEVICE" ]; then
   fox_get_target_device
fi

if [ "$1" = "$FDEVICE" -o "$FOX_BUILD_DEVICE" = "$FDEVICE" ]; then
    export FOX_BUILD_DEVICE="$FDEVICE"
    export FOX_USE_BASH_SHELL=1
    export FOX_USE_SED_BINARY=1
    export FOX_USE_TAR_BINARY=1
    export FOX_ENABLE_APP_MANAGER=1
    export OF_SUPPORT_OZIP_DECRYPTION=1
    export OF_USE_LEGACY_BATTERY_SERVICES=1
    export OF_WIPE_METADATA_AFTER_DATAFORMAT=1
    export OF_SKIP_FBE_DECRYPTION=1
    export OF_FBE_METADATA_MOUNT_IGNORE=1
    export OF_DEFAULT_KEYMASTER_VERSION=4.0
    export OF_USE_MAGISKBOOT=1
    export OF_USE_MAGISKBOOT_FOR_ALL_PATCHES=1
    export OF_FLASHLIGHT_ENABLE=1
    export OF_FL_PATH1="/sys/devices/platform/flashlights_mt6360/torchbrightness"
    export OF_MAINTAINER="seas"
    export FOX_VARIANT="k419"
else
    if [ -z "$FOX_BUILD_DEVICE" -a -z "$BASH_SOURCE" ]; then
        echo "I: This script requires bash. Not processing the $FDEVICE $(basename $0)"
    fi
fi
