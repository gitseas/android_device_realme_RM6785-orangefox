LOCAL_PATH := $(call my-dir)

ifeq ($(TARGET_DEVICE),RM6785)
include $(call all-makefiles-under,$(LOCAL_PATH))
endif
