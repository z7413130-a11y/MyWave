TARGET := iphone:clang:latest:14.0
INSTALL_TARGET_PROCESSES = Spotify
ARCHS = arm64
include $(THEOS)/makefiles/common.mk
TWEAK_NAME = MyWave
MyWave_FILES = $(shell find Sources/MyWave \( -name '*.swift' -o -name '*.m' \))
MyWave_SWIFTFLAGS = -Osize
MyWave_FRAMEWORKS = UIKit SwiftUI WebKit Foundation
include $(THEOS_MAKE_PATH)/tweak.mk
