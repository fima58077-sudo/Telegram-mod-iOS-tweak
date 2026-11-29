#import <UIKit/UIKit.h>

/// Верхний экран Telegram (экраны самого твика пропускаются)
UIViewController *TWKTopVC(void);

NSString *TWKVersionText(void);
NSString *TWKPermissionsText(void);
NSString *TWKStatusText(void);
NSArray<NSString *> *TWKClassNames(NSString *filter, NSUInteger limit);
NSString *TWKHierarchyDump(void);
NSString *TWKReportText(void);
