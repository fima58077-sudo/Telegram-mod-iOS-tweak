#import <UIKit/UIKit.h>
#import "TWKCore.h"

// Минимум хуков, чтобы не нарушать работу Telegram: только установка жеста открытия настроек.
%hook UIWindow
- (void)makeKeyAndVisible {
    %orig;
    TWKInstallGesture(self);
}
- (void)becomeKeyWindow {
    %orig;
    TWKInstallGesture(self);
}
%end

%ctor {
    %init;
    TWKCoreStart();
}
