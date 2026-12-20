#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

extern const CGFloat MBMenuBarHeightDefault;

CGFloat MBMenuBarHeight(void);

@interface MBTheme : NSObject
+ (BOOL)isDark;
+ (UIColor *)menuBarTextColor;
+ (UIColor *)menuBarSecondaryTextColor;
+ (UIColor *)menuBarDividerColor;
+ (UIColor *)menuHighlightColor;
+ (void)menuBarThemeDidChange;
@end

NS_ASSUME_NONNULL_END
