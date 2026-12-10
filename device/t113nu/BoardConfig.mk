# BoardConfig.mk for the Samsung Galaxy Tab 3 Lite 7.0 VE (SM-T113NU,
# "goyavewifixtc"): Spreadtrum SC7730S (SC8830 family, Cortex-A7), 1 GB RAM,
# 1024x600 landscape-native LCD (vx5b3d bridge), Zinitix BT532 touch, eMMC.
#
# Found by the build as vendor/*/$(TARGET_PRODUCT)/BoardConfig.mk.

TARGET_BOARD_PLATFORM := sc8830
TARGET_BOOTLOADER_BOARD_NAME := t113nu

# Android 1.0 only knows armeabi; ARMv7 cores run it fine with the
# bionic-armv7-tls patch from vendor_mlx.
TARGET_CPU_ABI := armeabi

TARGET_NO_BOOTLOADER := true
TARGET_NO_RADIOIMAGE := true

# Our own init.rc (mounts by partition name, see init/devices.c patch).
TARGET_PROVIDES_INIT_RC := true

BOARD_USES_GENERIC_AUDIO := true
BOARD_HAVE_BLUETOOTH := false
USE_CAMERA_STUB := true

# The boot.img that make produces is NOT flashable on this device (no SPRD
# device tree, 4096-byte pages from the mkbootimg patch). The real boot.img is
# assembled by tools/mkbootimg_sprd.py; this cmdline is what it uses too.
BOARD_KERNEL_CMDLINE := console=ttyS1,115200n8 androidboot.hardware=t113nu

# Partition sizes (bytes) from the stock T113NUUBU0AQB1 firmware.
BOARD_BOOTIMAGE_MAX_SIZE := 16777216
BOARD_RECOVERYIMAGE_MAX_SIZE := 16777216
BOARD_SYSTEMIMAGE_MAX_SIZE := 1572864000
BOARD_USERDATAIMAGE_MAX_SIZE := 536870912
BOARD_FLASH_BLOCK_SIZE := 4096
