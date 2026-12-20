#import <Foundation/Foundation.h>
#import "MBCore.h"

NS_ASSUME_NONNULL_BEGIN

@interface MBAppMenuController : NSObject

- (void)setFrontmostApplication:(NSString *)bundleID name:(NSString *)name;
- (MBMenu *)buildAppleMenu;
- (MBMenu *)buildAppMenu;
- (MBMenu *)buildFileMenu;
- (MBMenu *)buildEditMenu;
- (MBMenu *)buildViewMenu;
- (MBMenu *)buildGoMenu;
- (MBMenu *)buildWindowMenu;
- (MBMenu *)buildHelpMenu;

@end

NS_ASSUME_NONNULL_END
