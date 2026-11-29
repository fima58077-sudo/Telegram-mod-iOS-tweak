#import <UIKit/UIKit.h>

UIColor *TWKHex(unsigned int v);
UIColor *TWKDyn(unsigned int light, unsigned int dark);
unsigned int TWKMix(unsigned int a, unsigned int b, CGFloat t);
BOOL TWKParseHex(NSString *s, unsigned int *out);
NSString *TWKHexString(unsigned int v);
NSArray<NSDictionary *> *TWKPalettes(void);

unsigned int TWKPrimaryHex(void);
void TWKResetAccent(void);
CGFloat TWKRadius(void);
UIUserInterfaceStyle TWKInterfaceStyle(void);

UIColor *TWKBg(void);
UIColor *TWKSurface(void);
UIColor *TWKOnSurface(void);
UIColor *TWKOnVar(void);
UIColor *TWKPrimary(void);
UIColor *TWKContainer(void);
UIColor *TWKOnContainer(void);
UIColor *TWKOnPrimary(void);
