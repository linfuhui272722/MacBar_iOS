#import <Foundation/Foundation.h>

@interface MBMenuExtraLoader : NSObject
+ (instancetype)sharedLoader;
- (void)loadAutoloadedExtras;
@end
