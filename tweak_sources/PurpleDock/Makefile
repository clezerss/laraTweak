ARCHS = arm64 arm64e
TARGET = iphone:clang:latest:15.0
include $(THEOS)/makefiles/common.mk
TWEAK_NAME = PurpleDock
PurpleDock_FILES = Tweak.x
PurpleDock_CFLAGS = -fobjc-arc
include $(THEOS_MAKE_PATH)/tweak.mk
