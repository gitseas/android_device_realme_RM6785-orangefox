DEVICE_PATH := device/realme/RM6785

# Non-A/B with dynamic partitions
AB_OTA_UPDATER := false
PRODUCT_USE_DYNAMIC_PARTITIONS := true

# API levels
PRODUCT_SHIPPING_API_LEVEL := 29
BOARD_SHIPPING_API_LEVEL := 29

# Bypass Lock State for Kaeru LK (used by libfs_avb patch)
$(call soong_config_set_bool,fastbootd,bypass_lock_state,true)

# Essential recovery binaries
PRODUCT_PACKAGES += \
    fastbootd \
    android.hardware.fastboot@1.1-impl-mock \
    sg_write_buffer \
    f2fs_io \
    check_f2fs

# Soong namespaces
PRODUCT_SOONG_NAMESPACES += \
    $(DEVICE_PATH)

# Recovery device overlay directory
TARGET_RECOVERY_DEVICE_DIRS += $(DEVICE_PATH)

# Display, USB, Crypto & TEE properties
PRODUCT_PROPERTY_OVERRIDES += \
    ro.sf.lcd_density=420 \
    ro.recovery.usb.vid=18D1 \
    ro.recovery.usb.adb.pid=D001 \
    ro.recovery.usb.fastboot.pid=4EE0 \
    vendor.usb.controller=usb0 \
    ro.soc.model=MT6785 \
    ro.crypto.dm_default_key.options_format.version=2 \
    ro.crypto.volume.filenames_mode=aes-256-cts \
    ro.crypto.volume.metadata.method=dm-default-key \
    ro.crypto.volume.options=::v2 \
    ro.vendor.mtk_tee_gp_support=1 \
    ro.hardware.kmsetkey=trustonic \
    ro.vendor.mtk_trustonic_tee_support=1 \
    persist.sys.fuse.passthrough.enable=true

# Workarounds
BUILD_BROKEN_DUP_RULES := true
RELAX_USES_LIBRARY_CHECK := true
