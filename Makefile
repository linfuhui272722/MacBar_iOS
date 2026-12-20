THEOS_PACKAGE_SCHEME = rootless
TARGET := iphone:clang:15.6:14.0
INSTALL_TARGET_PROCESSES = SpringBoard
ARCHS = arm64 arm64e

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = iPadMenuBar

iPadMenuBar_FILES = Tweak.xm \
	Source/MBCore.m \
	Source/NSStatusBar.m \
	Source/NSStatusItem.m \
	Source/NSStatusBarButton.m \
	Source/NSMenu.m \
	Source/NSMenuExtra.m \
	Source/MBMenuPopupView.m \
	Source/MBMenuExtraLoader.m \
	Source/MBMenuBarView.m \
	Source/MBMenuBarController.m \
	Source/MBAppMenuController.m \
	Source/MBSystemWindow.m \
	Source/Extras/AppleClockExtra.m \
	Source/Extras/BatteryExtra.m \
	Source/Extras/AppleVolumeExtra.m \
	Source/Extras/AirPortExtra.m \
	Source/Extras/AppleBluetoothExtra.m \
	Source/Extras/AppleVPNExtra.m \
	Source/Extras/DisplaysExtra.m

iPadMenuBar_CFLAGS = -fobjc-arc -Wall -Wno-unused-variable -Wno-unused-function -Wno-nullability-completeness -Wno-deprecated-declarations -I$(THEOS_PROJECT_DIR)/Headers -I$(THEOS_PROJECT_DIR)/Source
iPadMenuBar_FRAMEWORKS = UIKit Foundation CoreGraphics QuartzCore

include $(THEOS_MAKE_PATH)/tweak.mk
