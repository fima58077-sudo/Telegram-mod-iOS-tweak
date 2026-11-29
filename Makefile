TARGET := iphone:clang:latest:14.0
ARCHS = arm64 arm64e
INSTALL_TARGET_PROCESSES = Telegram

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = TelegramTweak

TelegramTweak_FILES = Tweak.x TWKConfig.m TWKTheme.m TWKFeatures.m TWKTools.m TWKCore.m TWKSettings.m
TelegramTweak_CFLAGS = -fobjc-arc -Wno-deprecated-declarations -Wno-unused-variable -Wno-error
TelegramTweak_FRAMEWORKS = UIKit QuartzCore AVFoundation Photos LocalAuthentication

include $(THEOS_MAKE_PATH)/tweak.mk
