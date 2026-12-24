# OrangeFox Recovery — realme RM6785 (4.19)

Device tree for `fox_16.0` (R12.0) targeting 4.19 custom ROMs on RM6785 / MT6785. Tested on realme Narzo 20 Pro (`RMX2161L1`, `prjname=20682`) running VoltageOS 17.

## What works
- Boot, display (`1080x2400`, `BGRA_8888`, notch offsets), touch, backlight, vibration, torch
- Kernel `4.19` (`f957aea25`, `CONFIG_UNICODE=y`, `inlinecrypt`, `dm-default-key`, `f2fs`, `erofs`)
- `/metadata` mapped to real `md_udc` (`sdc15`), `/cache` (`sdc50`), dynamic partitions
- Decryption (FBEv2 via Trustonic Keymaster 4.0 + Gatekeeper 1.0)
- `fastbootd`, ADB, sideload, MTP (`ffs.mtp`), OTG (`usb0/11200000.xhci*`), MicroSD

## Decryption & SPL handling
`recovery/root/system/bin/prepdecrypt.sh` runs in `on post-fs` before `recovery` / `hwservicemanager` / `keymaster@4.0` start. It maps `system` and `vendor` read-only with `lptools`, validates and applies only the three props Trustonic KM4 reads (`ro.build.version.release`, `ro.build.version.security_patch`, `ro.vendor.build.security_patch`) via `resetprop`, logs to `/tmp/prepdecrypt.log`, and unmaps both before `on boot`.

If either partition fails to mount or fails format validation, props are left untouched. If `vendor` mounts and omits `ro.vendor.build.security_patch`, the default prop is deleted so Keymaster falls back to `os_patchlevel` itself.

## Build
```bash
mkdir -p ~/fox_16.0 && cd ~/fox_16.0
repo init --depth=1 -u https://gitlab.com/OrangeFox/Manifest.git -b fox_16.0
repo sync -c -j4 --no-clone-bundle --no-tags

git clone -b orangefox-16.0-k419 \
    https://github.com/gitseas/android_device_realme_RM6785-orangefox.git \
    device/realme/RM6785

# Only needed if using Kaeru LK
git -C system/core am ../../device/realme/RM6785/patches/0001-*.patch

export LC_ALL=C
export FOX_BUILD_DEVICE=RM6785
export ALLOW_MISSING_DEPENDENCIES=true
source build/envsetup.sh
lunch twrp_RM6785-bp2a-eng
mka recoveryimage
```

Outputs are in `out/target/product/RM6785/`.

## Notes
- Only tested on `RMX2161L1` with a 4.19 Trustonic ROM (VoltageOS 17). Cross-SPL / cross-Android-version decryption is untested so far.
- Not for legacy 4.14 stock Realme UI builds (`musb-hdrc` / `f_mtp`).
- Check `/tmp/prepdecrypt.log` via ADB if decryption fails after a ROM update.
