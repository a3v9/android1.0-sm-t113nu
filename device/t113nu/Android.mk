LOCAL_PATH := $(call my-dir)

ifeq ($(TARGET_PRODUCT),t113nu)

# Stock SM-T113NU kernel (3.10.17, from T113NUUBU0AQB1 boot.img). The build's
# own boot.img is only an intermediate; see tools/mkbootimg_sprd.py.
ifeq ($(TARGET_PREBUILT_KERNEL),)
TARGET_PREBUILT_KERNEL := $(LOCAL_PATH)/kernel
endif

file := $(INSTALLED_KERNEL_TARGET)
ALL_PREBUILT += $(file)
$(file): $(TARGET_PREBUILT_KERNEL) | $(ACP)
	$(transform-prebuilt-to-target)

# subdirs (vtouch)
include $(call all-subdir-makefiles)

endif
