#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface MBMenuBarController : UIViewController
+ (instancetype)sharedController;
- (void)installOnActiveScene;
- (void)setLockScreenActive:(BOOL)locked;
- (void)refreshFrontmostApplication;
- (void)dismissActiveMenu;
- (void)toggleBarPosition;
- (void)toggleBlockTopPullDown;
- (BOOL)isAutoHideInAppsEnabled;
- (void)toggleAutoHideInApps;
- (BOOL)isAppShiftBelowBarEnabled;
- (void)toggleAppShiftBelowBar;
- (void)temporarilyHideForSeconds:(NSTimeInterval)seconds;
- (BOOL)isBelowStatusBar;
- (BOOL)isBlockTopPullDownEnabled;
- (BOOL)isBlockingTopPullDown;

- (void)showModalTitle:(NSString *)title
               message:(NSString *)message
          confirmTitle:(nullable NSString *)confirmTitle
                target:(nullable id)target
                action:(nullable SEL)action;
- (void)dismissModal;
- (void)showAboutThisDevice;
- (void)showSystemPreferencesPane:(nullable NSString *)pane;
@end

NS_ASSUME_NONNULL_END
