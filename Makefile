THEOS ?= $(HOME)/theos
THEOS_PACKAGE_SCHEME = rootless
TARGET = iphone:clang:latest:16.0
ARCHS = arm64 arm64e

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = CodaFluidPages
CodaFluidPages_FILES = Tweak.xm
CodaFluidPages_CFLAGS = -fobjc-arc
CodaFluidPages_FRAMEWORKS = UIKit QuartzCore
CodaFluidPages_PACKAGE_VERSION = 1.0.0
CodaFluidPages_PACKAGE_ARCH = iphoneos-arm64

include $(THEOS_MAKE_PATH)/tweak.mk
