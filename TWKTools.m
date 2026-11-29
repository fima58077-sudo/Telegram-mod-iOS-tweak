#import "TWKTools.h"
#import "TWKConfig.h"
#import "TWKFeatures.h"
#import <objc/runtime.h>
#import <AVFoundation/AVFoundation.h>
#import <Photos/Photos.h>

static BOOL IsOurs(UIViewController *vc) {
    return [NSStringFromClass([vc class]) hasPrefix:@"TWK"];
}

UIViewController *TWKTopVC(void) {
    UIWindow *win = nil;
    for (UIWindow *w in [UIApplication sharedApplication].windows) {
        if (w.hidden || !w.rootViewController) continue;
        if ([NSStringFromClass([w class]) hasPrefix:@"TWK"]) continue;
        if (w.isKeyWindow) { win = w; break; }
        if (!win) win = w;
    }
    UIViewController *vc = win.rootViewController;
    for (int i = 0; i < 20 && vc; i++) {
        UIViewController *pres = vc.presentedViewController;
        if (pres) {
            if ([pres isKindOfClass:[UINavigationController class]] &&
                IsOurs([(UINavigationController *)pres viewControllers].firstObject)) break;
            vc = pres;
        } else if ([vc isKindOfClass:[UINavigationController class]] && [(UINavigationController *)vc topViewController]) {
            vc = [(UINavigationController *)vc topViewController];
        } else if ([vc isKindOfClass:[UITabBarController class]] && [(UITabBarController *)vc selectedViewController]) {
            vc = [(UITabBarController *)vc selectedViewController];
        } else {
            break;
        }
    }
    return vc;
}

NSString *TWKVersionText(void) {
    NSDictionary *info = [[NSBundle mainBundle] infoDictionary];
    return [NSString stringWithFormat:
        @"Telegram: %@ (сборка %@)\nBundle ID: %@\niOS: %@\nУстройство: %@\nТвик: %@",
        info[@"CFBundleShortVersionString"] ?: @"?", info[@"CFBundleVersion"] ?: @"?",
        [[NSBundle mainBundle] bundleIdentifier] ?: @"?",
        [UIDevice currentDevice].systemVersion, [UIDevice currentDevice].model, TWK_VERSION];
}

static NSString *AVStatus(NSInteger s) {
    switch (s) {
        case 0: return @"ещё не запрашивался";
        case 1: return @"ограничен системой";
        case 2: return @"запрещён";
        case 3: return @"разрешён";
        case 4: return @"ограниченный доступ";
        default: return @"неизвестно";
    }
}

NSString *TWKPermissionsText(void) {
    NSInteger cam = (NSInteger)[AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeVideo];
    NSInteger mic = (NSInteger)[AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeAudio];
    NSInteger photo = (NSInteger)[PHPhotoLibrary authorizationStatus];
    return [NSString stringWithFormat:
        @"Камера: %@\nМикрофон: %@\nФотографии: %@\n\nТвик только читает эти статусы и ничего не запрашивает. "
        @"Изменить доступ можно в Настройки iOS → Telegram.",
        AVStatus(cam), AVStatus(mic), AVStatus(photo)];
}

NSString *TWKStatusText(void) {
    NSMutableString *s = [NSMutableString string];
    NSInteger ready = 0, partial = 0;
    for (NSInteger i = 1; i <= 150; i++) {
        TWKStatus st = TWKFeatureStatus(i);
        if (st == TWKStatusReady) ready++;
        else if (st == TWKStatusPartial) partial++;
    }
    [s appendFormat:@"Реализовано: %ld\nЧастично: %ld\nЗапланировано: %ld\n\n✅ готово   🟡 частично   🕓 план\n",
        (long)ready, (long)partial, (long)(150 - ready - partial)];
    NSString *cur = nil;
    for (NSInteger i = 1; i <= 150; i++) {
        NSString *cat = TWKCategoryForFid(i);
        if (![cat isEqualToString:cur]) {
            [s appendFormat:@"\n— %@ —\n", cat];
            cur = cat;
        }
        TWKStatus st = TWKFeatureStatus(i);
        NSString *icon = st == TWKStatusReady ? @"✅" : (st == TWKStatusPartial ? @"🟡" : @"🕓");
        [s appendFormat:@"%@ №%ld %@\n", icon, (long)i, TWKFeatureTitle(i)];
    }
    [s appendString:@"\n🟡 — работает только в интерфейсе самого твика."];
    return s;
}

NSArray<NSString *> *TWKClassNames(NSString *filter, NSUInteger limit) {
    unsigned int count = 0;
    Class *list = objc_copyClassList(&count);
    NSMutableArray *out = [NSMutableArray array];
    for (unsigned int i = 0; i < count; i++) {
        NSString *name = [NSString stringWithUTF8String:class_getName(list[i])];
        if (!name) continue;
        if (!filter.length || [name rangeOfString:filter options:NSCaseInsensitiveSearch].location != NSNotFound) {
            [out addObject:name];
        }
    }
    free(list);
    [out sortUsingSelector:@selector(compare:)];
    if (limit && out.count > limit) return [out subarrayWithRange:NSMakeRange(0, limit)];
    return out;
}

/// Telegram строится на узлах AsyncDisplayKit: имя узла показывает настоящий класс элемента
static NSString *NodeName(UIView *v) {
    @try {
        id node = [v valueForKey:@"asyncdisplaykit_node"];
        if (node) return NSStringFromClass([node class]);
    } @catch (NSException *e) {
    }
    return nil;
}

static void DumpView(UIView *v, int depth, NSMutableString *out, NSInteger *lines) {
    if (*lines > 400 || depth > 8) return;
    (*lines)++;
    [out appendFormat:@"%*s%@ %@", depth * 2, "", NSStringFromClass([v class]), NSStringFromCGRect(v.frame)];
    NSString *node = NodeName(v);
    if (node) [out appendFormat:@"  node=%@", node];
    if ([v isKindOfClass:[UILabel class]]) {
        NSString *t = ((UILabel *)v).text;
        if (t.length) [out appendFormat:@" \"%@\"", [t substringToIndex:MIN((NSUInteger)24, t.length)]];
    }
    [out appendString:@"\n"];
    for (UIView *sub in v.subviews) DumpView(sub, depth + 1, out, lines);
}

NSString *TWKHierarchyDump(void) {
    UIViewController *vc = TWKTopVC();
    NSMutableString *out = [NSMutableString string];
    [out appendFormat:@"Экран: %@\n\n", NSStringFromClass([vc class])];
    NSInteger lines = 0;
    if (vc.viewIfLoaded) DumpView(vc.view, 0, out, &lines);
    return out;
}

NSString *TWKReportText(void) {
    NSMutableString *s = [NSMutableString string];
    [s appendString:@"=== Отчёт Telegram Tweak ===\n"];
    [s appendString:TWKVersionText()];
    [s appendString:@"\n\n=== Разрешения ===\n"];
    [s appendString:TWKPermissionsText()];
    [s appendString:@"\n\n=== Журнал (последние 30) ===\n"];
    NSArray *log = TWKLogLines();
    NSUInteger from = log.count > 30 ? log.count - 30 : 0;
    for (NSUInteger i = from; i < log.count; i++) [s appendFormat:@"%@\n", log[i]];
    [s appendString:@"\n=== Текущий экран ===\n"];
    [s appendString:TWKHierarchyDump()];
    return s;
}
