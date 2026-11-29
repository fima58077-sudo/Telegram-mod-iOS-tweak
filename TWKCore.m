#import "TWKCore.h"
#import "TWKConfig.h"
#import "TWKTheme.h"
#import "TWKSettings.h"
#import <objc/runtime.h>
#import <LocalAuthentication/LocalAuthentication.h>

#pragma mark - Открытие настроек жестом: три пальца, удержание

@interface TWKEntry : NSObject
+ (instancetype)shared;
- (void)longPress:(UILongPressGestureRecognizer *)g;
@end

@implementation TWKEntry
+ (instancetype)shared {
    static TWKEntry *e;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ e = [TWKEntry new]; });
    return e;
}
- (void)longPress:(UILongPressGestureRecognizer *)g {
    if (g.state == UIGestureRecognizerStateBegan) [TWKSettings open];
}
@end

static char kGesture;

void TWKInstallGesture(UIWindow *w) {
    if (!w || [NSStringFromClass([w class]) hasPrefix:@"TWK"]) return;
    if ([objc_getAssociatedObject(w, &kGesture) boolValue]) return;
    objc_setAssociatedObject(w, &kGesture, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    UILongPressGestureRecognizer *g = [[UILongPressGestureRecognizer alloc] initWithTarget:[TWKEntry shared] action:@selector(longPress:)];
    g.numberOfTouchesRequired = 3;
    g.minimumPressDuration = 0.7;
    g.cancelsTouchesInView = NO;
    g.delaysTouchesBegan = NO;
    g.delaysTouchesEnded = NO;
    [w addGestureRecognizer:g];
}

#pragma mark - Локальная блокировка настроек (пароль или Touch ID устройства)

void TWKAuthenticate(void (^done)(BOOL ok)) {
    LAContext *ctx = [LAContext new];
    NSError *err = nil;
    if (![ctx canEvaluatePolicy:LAPolicyDeviceOwnerAuthentication error:&err]) {
        TWKLog(@"Блокировка: проверка недоступна (%@)", err.localizedDescription ?: @"на устройстве не задан пароль");
        done(YES);
        return;
    }
    [ctx evaluatePolicy:LAPolicyDeviceOwnerAuthentication localizedReason:@"Открыть настройки твика"
                  reply:^(BOOL success, NSError *e) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!success) TWKLog(@"Блокировка: вход отклонён");
            done(success);
        });
    }];
}

#pragma mark - Закрытие содержимого в переключателе приложений

static UIWindow *gCover;

static void ShowCover(void) {
    if (!TWKBool(@"privacy_cover", NO) || gCover) return;
    UIWindowScene *scene = nil;
    for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
        if ([s isKindOfClass:[UIWindowScene class]]) { scene = (UIWindowScene *)s; break; }
    }
    UIWindow *w = scene ? [[UIWindow alloc] initWithWindowScene:scene] : [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    w.frame = UIScreen.mainScreen.bounds;
    w.windowLevel = UIWindowLevelAlert + 500;
    UIViewController *vc = [UIViewController new];
    vc.view.backgroundColor = TWKBg();
    UILabel *l = [UILabel new];
    l.text = @"🔒";
    l.font = [UIFont systemFontOfSize:64];
    [l sizeToFit];
    l.center = CGPointMake(vc.view.bounds.size.width / 2, vc.view.bounds.size.height / 2);
    l.autoresizingMask = UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin | UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
    [vc.view addSubview:l];
    w.rootViewController = vc;
    w.hidden = NO;
    gCover = w;
}

static void HideCover(void) {
    gCover.hidden = YES;
    gCover = nil;
}

void TWKCoreStart(void) {
    NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
    [nc addObserverForName:UIApplicationWillResignActiveNotification object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification *n) { ShowCover(); }];
    [nc addObserverForName:UIApplicationDidBecomeActiveNotification object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification *n) { HideCover(); }];
    TWKLog(@"Твик запущен в %@", [[NSBundle mainBundle] bundleIdentifier] ?: @"?");
}
