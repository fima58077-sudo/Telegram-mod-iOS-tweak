#import "TWKTheme.h"
#import "TWKConfig.h"

UIColor *TWKHex(unsigned int v) {
    return [UIColor colorWithRed:((v >> 16) & 0xFF) / 255.0 green:((v >> 8) & 0xFF) / 255.0 blue:(v & 0xFF) / 255.0 alpha:1.0];
}

UIColor *TWKDyn(unsigned int light, unsigned int dark) {
    return [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *t) {
        return t.userInterfaceStyle == UIUserInterfaceStyleDark ? TWKHex(dark) : TWKHex(light);
    }];
}

unsigned int TWKMix(unsigned int a, unsigned int b, CGFloat t) {
    unsigned int out = 0;
    for (int s = 16; s >= 0; s -= 8) {
        CGFloat ca = (a >> s) & 0xFF;
        CGFloat cb = (b >> s) & 0xFF;
        unsigned int c = (unsigned int)lround(ca * (1 - t) + cb * t);
        out |= (c << s);
    }
    return out;
}

BOOL TWKParseHex(NSString *s, unsigned int *out) {
    s = [[s stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] uppercaseString];
    if ([s hasPrefix:@"#"]) s = [s substringFromIndex:1];
    if (s.length != 6) return NO;
    NSCharacterSet *hexSet = [NSCharacterSet characterSetWithCharactersInString:@"0123456789ABCDEF"];
    if ([s rangeOfCharacterFromSet:[hexSet invertedSet]].location != NSNotFound) return NO;
    unsigned int v = 0;
    [[NSScanner scannerWithString:s] scanHexInt:&v];
    if (out) *out = v;
    return YES;
}

NSString *TWKHexString(unsigned int v) { return [NSString stringWithFormat:@"%06X", v & 0xFFFFFF]; }

NSArray<NSDictionary *> *TWKPalettes(void) {
    static NSArray *p;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        p = @[@{@"p": @0x7E57D1}, @{@"p": @0x4F83F1}, @{@"p": @0x2E9E5B}, @{@"p": @0xD6407A},
              @{@"p": @0xE8710A}, @{@"p": @0x00897B}, @{@"p": @0xD93025}, @{@"p": @0xF9AB00}];
    });
    return p;
}

unsigned int TWKPrimaryHex(void) {
    unsigned int c;
    NSString *s = TWKStr(@"accent_hex", @"");
    if (s.length && TWKParseHex(s, &c)) return c;
    NSInteger i = TWKInt(@"accent", 0);
    NSInteger n = (NSInteger)TWKPalettes().count;
    i = i < 0 ? 0 : (i >= n ? n - 1 : i);
    return [TWKPalettes()[i][@"p"] unsignedIntValue];
}

void TWKResetAccent(void) {
    TWKSetStr(@"accent_hex", @"");
    TWKSetInt(@"accent", 0);
}

CGFloat TWKRadius(void) {
    NSInteger r = TWKInt(@"radius", 24);
    return r < 8 ? 8 : (r > 36 ? 36 : r);
}

UIUserInterfaceStyle TWKInterfaceStyle(void) {
    switch (TWKInt(@"ui_mode", 0)) {
        case 1: return UIUserInterfaceStyleLight;
        case 2: return UIUserInterfaceStyleDark;
        default: return UIUserInterfaceStyleUnspecified;
    }
}

UIColor *TWKBg(void) { return TWKDyn(0xFEF7FF, 0x141218); }
UIColor *TWKSurface(void) { return TWKDyn(0xF3EDF7, 0x211F26); }
UIColor *TWKOnSurface(void) { return TWKDyn(0x1D1B20, 0xE6E0E9); }
UIColor *TWKOnVar(void) { return TWKDyn(0x49454F, 0xCAC4D0); }
UIColor *TWKPrimary(void) { unsigned int p = TWKPrimaryHex(); return TWKDyn(p, TWKMix(p, 0xFFFFFF, 0.35)); }
UIColor *TWKContainer(void) { unsigned int p = TWKPrimaryHex(); return TWKDyn(TWKMix(p, 0xFFFFFF, 0.78), TWKMix(p, 0x000000, 0.55)); }
UIColor *TWKOnContainer(void) { unsigned int p = TWKPrimaryHex(); return TWKDyn(TWKMix(p, 0x000000, 0.6), TWKMix(p, 0xFFFFFF, 0.8)); }

UIColor *TWKOnPrimary(void) {
    unsigned int p = TWKPrimaryHex();
    CGFloat lum = (((p >> 16) & 0xFF) * 0.2126 + ((p >> 8) & 0xFF) * 0.7152 + (p & 0xFF) * 0.0722) / 255.0;
    return TWKDyn(lum > 0.55 ? 0x1D1B20 : 0xFFFFFF, 0x1D1B20);
}
