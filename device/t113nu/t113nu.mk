#
# Android 1.0 for the Samsung Galaxy Tab 3 Lite 7.0 VE (SM-T113NU).
#

$(call inherit-product, build/target/product/generic.mk)

PRODUCT_NAME := t113nu
PRODUCT_DEVICE := t113nu
PRODUCT_MODEL := SM-T113NU
PRODUCT_MANUFACTURER := samsung
PRODUCT_BRAND := samsung

# Multi-touch -> single-touch proxy (Android 1.0 only understands ST).
PRODUCT_PACKAGES += vtouch

PRODUCT_COPY_FILES += \
	vendor/mlx/t113nu/init.rc:root/init.rc \
	vendor/mlx/t113nu/mountd.conf:system/etc/mountd.conf \
	vendor/mlx/t113nu/sci-keypad.kl:system/usr/keylayout/sci-keypad.kl \
	vendor/mlx/t113nu/gpio-keys.kl:system/usr/keylayout/gpio-keys.kl

# 7" 1024x600 panel, 154x90 mm -> ~169 dpi.
ADDITIONAL_BUILD_PROPERTIES += ro.sf.lcd_density=160

# No /dev/pmem on kernel 3.10.
ADDITIONAL_BUILD_PROPERTIES += debug.sf.use_pmem=0

# --- Orientation (needs patches/frameworks_policies_base-portrait-default.patch
#     and patches/frameworks_base-touch-rotation.patch) -----------------------
# The LCD scans out in landscape (1024x600), stock Samsung firmware turns it
# into a portrait device with ro.sf.hwrotation=270, and the BT532 touch panel
# reports portrait coordinates (600x1024). Android 1.0 has no hwrotation, so
# the window manager rotates instead:
#   portrait  (default, and what apps get unless they ask for landscape) = 270
#   landscape (apps that force landscape)                                = 0
# If the picture comes out upside down, set BOTH portrait_rotation and
# touch_rotation to 1 in /system/build.prop (they must always be equal).
ADDITIONAL_BUILD_PROPERTIES += \
	ro.mlx.portrait_rotation=3 \
	ro.mlx.landscape_rotation=0 \
	ro.mlx.touch_rotation=3

# Framebuffer channel order is auto-detected from the driver
# (patches/frameworks_base-fb-format-detect.patch). If red and blue are
# swapped on screen, force it with ro.mlx.fb_format=rgba (or bgra).
