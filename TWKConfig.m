#import "TWKConfig.h"

NSString *const TWKChanged = @"TWKChanged";

static NSString *K(NSString *k) { return [@"twk." stringByAppendingString:k]; }
static NSUserDefaults *D(void) { return [NSUserDefaults standardUserDefaults]; }

static BOOL IsService(NSString *k) {
    return [k isEqualToString:@"hist"] || [k isEqualToString:@"log"];
}

static void Notify(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        [[NSNotificationCenter defaultCenter] postNotificationName:TWKChanged object:nil];
    });
}

static void Record(NSString *k, id v) {
    if (IsService(k)) return;
    NSMutableArray *h = [([D() arrayForKey:K(@"hist")] ?: @[]) mutableCopy];
    [h addObject:@{@"t": @([[NSDate date] timeIntervalSince1970]), @"k": k, @"v": [v description] ?: @""}];
    while (h.count > 100) [h removeObjectAtIndex:0];
    [D() setObject:h forKey:K(@"hist")];
}

BOOL TWKBool(NSString *key, BOOL def) {
    id v = [D() objectForKey:K(key)];
    return v ? [v boolValue] : def;
}

void TWKSetBool(NSString *key, BOOL v) {
    [D() setBool:v forKey:K(key)];
    Record(key, @(v));
    Notify();
}

NSInteger TWKInt(NSString *key, NSInteger def) {
    id v = [D() objectForKey:K(key)];
    return v ? [v integerValue] : def;
}

void TWKSetInt(NSString *key, NSInteger v) {
    [D() setInteger:v forKey:K(key)];
    Record(key, @(v));
    Notify();
}

NSString *TWKStr(NSString *key, NSString *def) {
    NSString *v = [D() stringForKey:K(key)];
    return v.length ? v : def;
}

void TWKSetStr(NSString *key, NSString *v) {
    [D() setObject:v forKey:K(key)];
    Record(key, v);
    Notify();
}

id TWKObj(NSString *key) { return [D() objectForKey:K(key)]; }

void TWKSetObj(NSString *key, id obj) {
    if (obj) [D() setObject:obj forKey:K(key)];
    else [D() removeObjectForKey:K(key)];
    Notify();
}

void TWKResetKeys(NSArray<NSString *> *keys) {
    for (NSString *k in keys) {
        if (k.length) [D() removeObjectForKey:K(k)];
    }
    TWKLog(@"Сброшено параметров: %lu", (unsigned long)keys.count);
    Notify();
}

void TWKResetAll(void) {
    for (NSString *k in [[D() dictionaryRepresentation] allKeys]) {
        if ([k hasPrefix:@"twk."] && ![k isEqualToString:K(@"log")]) [D() removeObjectForKey:k];
    }
    TWKLog(@"Выполнен полный сброс настроек");
    Notify();
}

void TWKClearTemp(void) {
    [D() removeObjectForKey:K(@"log")];
    [D() removeObjectForKey:K(@"hist")];
    [[NSFileManager defaultManager] removeItemAtPath:TWKBackupPath() error:nil];
    Notify();
}

NSDictionary *TWKExportAll(void) {
    NSMutableDictionary *out = [NSMutableDictionary dictionary];
    for (NSString *k in [[D() dictionaryRepresentation] allKeys]) {
        if (![k hasPrefix:@"twk."]) continue;
        NSString *short_ = [k substringFromIndex:4];
        if (IsService(short_)) continue;
        out[short_] = [D() objectForKey:k];
    }
    return out;
}

NSInteger TWKImportAll(NSDictionary *dict) {
    NSInteger n = 0;
    for (NSString *k in dict) {
        id v = dict[k];
        if (IsService(k)) continue;
        if ([v isKindOfClass:[NSNumber class]] || [v isKindOfClass:[NSString class]] ||
            [v isKindOfClass:[NSArray class]] || [v isKindOfClass:[NSDictionary class]]) {
            [D() setObject:v forKey:K(k)];
            n++;
        }
    }
    TWKLog(@"Импортировано параметров: %ld", (long)n);
    Notify();
    return n;
}

void TWKLog(NSString *fmt, ...) {
    va_list ap;
    va_start(ap, fmt);
    NSString *msg = [[NSString alloc] initWithFormat:fmt arguments:ap];
    va_end(ap);
    NSDateFormatter *df = [NSDateFormatter new];
    df.dateFormat = @"yyyy-MM-dd HH:mm:ss";
    NSString *line = [NSString stringWithFormat:@"%@  %@", [df stringFromDate:[NSDate date]], msg];
    NSMutableArray *l = [([D() arrayForKey:K(@"log")] ?: @[]) mutableCopy];
    [l addObject:line];
    while (l.count > 200) [l removeObjectAtIndex:0];
    [D() setObject:l forKey:K(@"log")];
}

NSArray<NSString *> *TWKLogLines(void) {
    return [D() arrayForKey:K(@"log")] ?: @[];
}

NSArray<NSDictionary *> *TWKHistory(void) {
    return [D() arrayForKey:K(@"hist")] ?: @[];
}

NSString *TWKBackupPath(void) {
    NSString *dir = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
    return [dir stringByAppendingPathComponent:@"telegram_tweak_backup.json"];
}
