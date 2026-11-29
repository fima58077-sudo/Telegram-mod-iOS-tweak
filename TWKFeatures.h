#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, TWKStatus) {
    TWKStatusPlanned = 0,   // запланирована
    TWKStatusPartial = 1,   // работает частично
    TWKStatusReady = 2      // реализована
};

NSArray<NSString *> *TWKCategoryNames(void);
/// Номера функций 1...150
NSString *TWKFeatureTitle(NSInteger fid);
NSString *TWKCategoryForFid(NSInteger fid);
TWKStatus TWKFeatureStatus(NSInteger fid);
