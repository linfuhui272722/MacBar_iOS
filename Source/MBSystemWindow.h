#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

// Authentic macOS Big Sur native floating windows (About This Mac & System Preferences)
@interface MBSystemWindow : UIView

+ (instancetype)aboutWindowWithCloseTarget:(id)target action:(SEL)action;
+ (instancetype)preferencesWindowWithInitialPane:(nullable NSString *)pane
                                     closeTarget:(id)target
                                          action:(SEL)action;

// Hardware & storage helpers (accurate on iPadOS 15 APFS + Apple Silicon)
+ (NSString *)hardwareMachineID;
+ (NSString *)marketingModelName;
+ (NSString *)chipDisplayName;
+ (NSString *)osBuildString;
+ (NSInteger)roundedMemoryGB;
+ (void)getStorageTotalGB:(double *)outTotalGB freeGB:(double *)outFreeGB;

@end

NS_ASSUME_NONNULL_END
