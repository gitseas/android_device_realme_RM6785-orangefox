# OrangeFox Recovery Device Tree — realme RM6785 (4.19 Kernel)

OrangeFox Recovery (`fox_16.0` / R12.0, Android 16 base) device tree for **realme Narzo 20 Pro (`RMX2161L1`, `prjname=20682`)** and the unified **RM6785 / MediaTek MT6785** 4.19 family (`RMX2151`/`RMX2153`/`RMX2155`/`RMX2156`/`RMX2161`/`RMX2163`/`RMX2001` series).

## Verified Status (Hardware Tested on `RMX2161L1`, VoltageOS 17 / 4.19)
- Clean **4.19 kernel** (`f957aea25`, `CONFIG_UNICODE=y`, `inlinecrypt`, `dm-default-key`, `fsverity`, `f2fs`, `erofs`)
- Real `/metadata` mapped to **`/dev/block/by-name/md_udc`** (`sdc15`), wiped cleanly on Format Data (`OF_WIPE_METADATA_AFTER_DATAFORMAT := 1`)
- Casefolded F2FS `/data` and `/cache` (`sdc50`) mount cleanly
- **Android 17 FBEv2 decryption** via Trustonic TEE + Keymaster 4.0 + Gatekeeper 1.0 (`android.hardware.gatekeeper@1.0-impl.so`)
- **`fastbootd`** working (`GetDeviceLockStatus()` returns `false` on `fox_16.0`, guarded Kaeru LK `libfs_avb` patch in `patches/`, `health-hal-2-1` started on demand)
- **USB (`usb0`)**: ADB (`18D1:D001`), sideload, MTP+ADB (`22D9:2765`, FunctionFS `ffs.mtp`), fastboot (`18D1:4EE0`), OTG (`usb0/11200000.xhci*`), MicroSD
- **Display / UI / Hardware**: `1080x2400`, `BGRA_8888`, `420` dpi, `TW_Y_OFFSET := 115` / `TW_H_OFFSET := -115`, backlight (`4095`), vibration (`/sys/class/leds/vibrator`), torch (`/tmp/torch` wrapper → `flashlights_mt6360/torchbrightness`, max `8`), legacy sysfs battery service
- **Fast boot**: `mobicore` starts early in `on fs` (eliminates the 40s Trustonic wait); includes `system/etc/vintf/manifest.xml` (`hwservicemanager`) and `system/etc/task_profiles.json` (`logd`)

## Build Instructions

```bash
mkdir -p ~/fox_16.0 && cd ~/fox_16.0
repo init --depth=1 -u https://gitlab.com/OrangeFox/Manifest.git -b fox_16.0
repo sync -c -j4 --no-clone-bundle --no-tags

git clone -b orangefox-16.0-k419 \
    https://github.com/gitseas/android_device_realme_RM6785-orangefox.git \
    device/realme/RM6785

# Apply guarded Kaeru LK libfs_avb patch (optional unless using Kaeru LK)
git -C system/core am ../../device/realme/RM6785/patches/0001-*.patch

export LC_ALL=C
export FOX_BUILD_DEVICE=RM6785
export ALLOW_MISSING_DEPENDENCIES=true
source build/envsetup.sh
lunch twrp_RM6785-bp2a-eng
mka recoveryimage
```

Outputs:
- `out/target/product/RM6785/OrangeFox-R12.0_k419-Unofficial-RM6785.img` (64 MiB)
- `out/target/product/RM6785/OrangeFox-R12.0_k419-Unofficial-RM6785.zip`

## Notes
- Only hardware-tested on `RMX2161L1` (`prjname=20682`) with a 4.19 Trustonic ROM (VoltageOS 17).
- `PLATFORM_SECURITY_PATCH` is currently set to `2026-12-01` (`PLATFORM_VERSION := 17.0.0`) to match the ROM's runtime props for Trustonic Keymaster 4.0 keyblob unwrapping. For a different SPL or Android release, adjust those values or add a `prepdecrypt.sh` script to read `build.prop` dynamically before Keymaster starts.
- Designed for **4.19 custom ROMs**, not legacy 4.14 stock Realme UI 1/2 (`musb-hdrc` / `f_mtp`).
