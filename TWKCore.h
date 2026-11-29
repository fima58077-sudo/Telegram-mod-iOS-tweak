#import <UIKit/UIKit.h>

void TWKCoreStart(void);
void TWKInstallGesture(UIWindow *w);
void TWKAuthenticate(void (^done)(BOOL ok));
