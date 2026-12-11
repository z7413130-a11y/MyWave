TARGET := iphone:clang:latest:14.0
INSTALL_TARGET_PROCESSES = Spotify
ARCHS = arm64
include $(THEOS)/makefiles/common.mk
TWEAK_NAME = MyWave MyWaveProbe
MyWave_FILES = Sources/MyWave/MWEntry.m Sources/MyWave/MWScreen.m Sources/MyWave/MWBridge.m Sources/MyWave/MWNativePlayer.m
MyWave_CFLAGS = -fobjc-arc
MyWave_FRAMEWORKS = Foundation UIKit WebKit
MyWaveProbe_FILES = Sources/MyWaveProbe/MyWaveProbe.m
MyWaveProbe_FRAMEWORKS = Foundation
MyWaveProbe_CFLAGS = -fobjc-arc
include $(THEOS_MAKE_PATH)/tweak.mk
