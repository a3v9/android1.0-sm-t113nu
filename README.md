# Android 1.0 for the Samsung SM-T113NU (Galaxy Tab 3 Lite 7.0 VE)

A device tree, source patches and a build pipeline that turn the AOSP 1.0
source (FroyoComb reconstruction) plus
[MLXProjects/android_vendor_mlx](https://github.com/MLXProjects/android_vendor_mlx)
into a **TWRP-flashable zip** for the SM-T113NU. The default orientation is
**portrait**.

> Status: the GitHub Actions build completes (about 20 min) and produces the
> flashable zip. The zip was inspected: boot.img holds the stock kernel and
> dt.img, the ramdisk has this init.rc, vtouch and adbd, and the patched code
> is present in init, services.jar, android.policy.jar and libui.so. It has
> **not** been booted on a tablet yet. Expect to iterate.

## What's here

| Path | What it is |
|---|---|
| `device/t113nu/` | Device tree. Goes into the source tree as `vendor/mlx/t113nu`. Includes the stock 3.10.17 kernel and the SPRD `dt.img` from T113NUUBU0AQB1. |
| `patches/` | Four source patches, applied after the MLX ones (see below). |
| `build/build.sh` | One command: sync → patch → build in Ubuntu 12.04 → zip. Needs Docker. |
| `build/sync.py` | Fetches the 1.0 tree without `repo` (all projects are pinned SHAs), plus `arm-eabi-4.4.0` and vendor_mlx. |
| `build/prepare.sh` | Installs the device tree and buildspec.mk, then applies MLX + T113NU patches. |
| `build/Dockerfile` | Ubuntu 12.04 + gcc-4.4 + Sun JDK 1.5.0_22 (checksum-verified). |
| `tools/mkbootimg_sprd.py` | Builds a boot.img this bootloader accepts: 2048-byte pages, with the SPRD device tree appended. The stock image rebuilt with it comes out byte-identical (signature excluded). |
| `tools/package.py` | Turns the build output into the flashable zip. |
| `flashable/update-binary` | Shell installer that TWRP runs. |
| `.github/workflows/build.yml` | Builds the zip on GitHub Actions if you have no Linux machine. |

## Building

### Option A: GitHub Actions (no Linux PC needed)
1. Push this folder to a GitHub repository. A private repo is fine.
2. Go to **Actions → Build Android 1.0 for SM-T113NU → Run workflow**.
3. Download the `Android-1.0-SM-T113NU` artifact when it finishes, which takes about 1–2 h.

### Option B: Linux or WSL2 with Docker
```
bash build/build.sh            # result: work/out/Android-1.0-SM-T113NU-<date>.zip
```
You need about 15 GB of free disk and 4 GB or more of RAM. Set `JOBS=` to limit parallelism.

## Flashing
1. Back up anything you care about. The zip **formats /system** and **wipes /data**. It
   keeps `/data/media`, so internal-storage files stay. It also wipes /cache.
2. Install a TWRP build for the SM-T113NU (goyavewifi) with Odin, if you
   haven't already.
3. In TWRP, choose **Install** and pick the zip. The installer refuses to run on any other device.
4. Reboot. The first boot spends a few minutes optimizing the system apps (dexopt).

**To go back:** flash the stock `T113NUUBU0AQB1_..._HOME.tar.md5` with Odin.
The zip only writes to the KERNEL, system, userdata and CSC partitions.
Recovery, EFS, modem and bootloader are left alone.

## How the tablet-specific parts work

**Portrait by default.** The LCD scans out natively in landscape (1024×600,
`vx5b3d` bridge). Stock firmware makes the tablet portrait with
`ro.sf.hwrotation=270`. The touch controller (Zinitix BT532) reports
*portrait* coordinates (0–599 × 0–1023). Android 1.0 has no hwrotation, so:

- `frameworks_policies_base-portrait-default.patch`: the window manager
  uses `ro.mlx.portrait_rotation` (3 = 270°) for normal and portrait apps, and
  `ro.mlx.landscape_rotation` (0) for apps that force landscape.
- `frameworks_base-touch-rotation.patch`: touch coordinates are corrected by
  `ro.mlx.touch_rotation` (3), so touches line up in both orientations.

If the picture comes out **upside down**, set both values to 1 in
`/system/build.prop` (via `adb shell` or the TWRP file manager) and reboot:
```
ro.mlx.portrait_rotation=1
ro.mlx.touch_rotation=1
```
The two values must always be equal.

**Partitions.** Android 1.0's init only creates `/dev/block/mmcblk0pN` and only
handles device numbers ≤ 255. `system_core-init-byname-devnum.patch` makes it
use full Linux device numbers. It also creates `/dev/block/by-name/<PARTNAME>`
from the kernel's uevents, which lets `init.rc` mount `system`, `userdata` and
`CSC` without hard-coding partition numbers.

**Display format.** The framebuffer is 32 bpp, triple-buffered (`sprdfb`).
`frameworks_base-fb-format-detect.patch` picks RGBA or BGRA from what the driver
reports back, instead of hard-coding BGRA. If red and blue are swapped, add
`ro.mlx.fb_format=rgba` (or `bgra`) to `/system/build.prop`.

**Boot image.** The build's own `boot.img` is not used. `package.py` rebuilds it
from the stock kernel, the SPRD `dt.img` and the 1.0 ramdisk, with the stock
2048-byte page size. For that reason MLX's `mkbootimg-pagesize` patch is
skipped.

## Known gaps (expected on Android 1.0 + kernel 3.10)
- **No Wi-Fi, Bluetooth, sound, camera or sensors.** 1.0 has no drivers or HALs
  for this hardware. No GPU acceleration either: everything renders in software.
- **Fixed brightness.** It is set once in `init.rc` (`/sys/class/backlight/panel/brightness`).
- **ADB may not work.** vendor_mlx notes that 1.0's adbd fails on kernels newer than 3.8.
  The UART console is `ttyS1`.
- Touch only works if MLX's `vtouch` proxy picks up the BT532 node. It forwards the
  first finger only, because Android 1.0 is single-touch.
- The touchscreen also wakes the screen (MLX `gui-fix-input`).
- `mountd` is pointed at the microSD card (`mmcblk1`). Never point it at
  `mmcblk0`, which is the internal eMMC.

## Credits
AOSP 1.0 (Apache 2.0); FroyoComb for reconstructing the 1.0 manifests;
MLXProjects for vendor_mlx, its patches and vtouch. The kernel and `dt.img` are
from Samsung's T113NUUBU0AQB1 firmware.
