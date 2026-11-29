#import <Foundation/Foundation.h>

#define TWK_VERSION @"0.1.0"

extern NSString *const TWKChanged;

BOOL TWKBool(NSString *key, BOOL def);
void TWKSetBool(NSString *key, BOOL v);
NSInteger TWKInt(NSString *key, NSInteger def);
void TWKSetInt(NSString *key, NSInteger v);
NSString *TWKStr(NSString *key, NSString *def);
void TWKSetStr(NSString *key, NSString *v);
id TWKObj(NSString *key);
void TWKSetObj(NSString *key, id obj);

/// Сброс списка ключей (категория) и всех настроек
void TWKResetKeys(NSArray<NSString *> *keys);
void TWKResetAll(void);
/// Очистка временных данных твика: журнал, история, резервные копии
void TWKClearTemp(void);

NSDictionary *TWKExportAll(void);
NSInteger TWKImportAll(NSDictionary *dict);

void TWKLog(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);
NSArray<NSString *> *TWKLogLines(void);
NSArray<NSDictionary *> *TWKHistory(void);

NSString *TWKBackupPath(void);
