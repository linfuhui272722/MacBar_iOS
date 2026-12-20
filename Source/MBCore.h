#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

extern const CGFloat MBVariableStatusItemLength;
extern const CGFloat MBMenuBarHeightDefault;

CGFloat MBMenuBarHeight(void);
NSString *MBLocalizedString(NSString *key);
Class _Nullable MBClassNamed(NSString *name);

// Non-blocking background launchers
void MBOpenSystemURL(NSString *urlString);
void MBOpenApplication(NSString *bundleID);

// Live system setting toggles
BOOL MBIsDarkModeEnabled(void);
void MBSetDarkModeEnabled(BOOL enabled);
float MBGetSystemBrightness(void);
void MBSetSystemBrightness(float level);
BOOL MBIsLowPowerModeEnabled(void);
void MBSetLowPowerModeEnabled(BOOL enabled);
BOOL MBIsAirplaneModeEnabled(void);
void MBSetAirplaneModeEnabled(BOOL enabled);
NSString *MBPrimaryIPv4Address(void);
BOOL MBIsVPNConnected(NSString * _Nullable * _Nullable outIface, NSString * _Nullable * _Nullable outIP);

// Authentic macOS Big Sur UI helpers
UIColor *MBElCapitanBlueColor(void);
UIColor *MBBigSurAccentBlue(void);
UIImage *MBElCapitanSliderThumbImage(void);
UIImage *MBBigSurSliderThumbImage(void);
UIView *MBBigSurMakeHeaderSwitchRow(NSString *title, BOOL isOn, id target, SEL action, UISwitch * _Nullable * _Nullable outSwitch);
UIView *MBBigSurMakeSliderControl(NSString *title,
                                  NSString *leftSymbol,
                                  NSString *rightSymbol,
                                  float value,
                                  float minVal,
                                  float maxVal,
                                  id target,
                                  SEL action,
                                  UILabel * _Nullable * _Nullable outValueLabel,
                                  UISlider * _Nullable * _Nullable outSlider);

@class MBStatusBar;
@class MBStatusItem;
@class MBMenu;
@class MBMenuExtra;

@interface MBMenuItem : NSObject
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy, nullable) NSString *subtitle;
@property (nonatomic, copy, nullable) NSString *keyEquivalent;
@property (nonatomic, copy, nullable) NSString *iconName;
@property (nonatomic, copy, nullable) NSString *trailingIconName;
@property (nonatomic, strong, nullable) UIColor *iconBadgeColor;
@property (nonatomic, nullable) SEL action;
@property (nonatomic, weak, nullable) id target;
@property (nonatomic, strong, nullable) id representedObject;
@property (nonatomic, strong, nullable) UIImage *image;
@property (nonatomic, assign) BOOL enabled;
@property (nonatomic, assign) BOOL isHeader;
@property (nonatomic, assign) NSInteger state;
@property (nonatomic, assign, getter=isSeparatorItem) BOOL separator;
@property (nonatomic, strong, nullable) UIView *customView;
@property (nonatomic, assign) CGFloat customHeight;

+ (instancetype)separatorItem;
+ (instancetype)headerItemWithTitle:(NSString *)title;
+ (instancetype)itemWithCustomView:(UIView *)view height:(CGFloat)height;
- (instancetype)initWithTitle:(NSString *)title action:(nullable SEL)action target:(nullable id)target;
@end

@interface MBMenu : NSObject
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) BOOL popoverStyle;
@property (nonatomic, readonly) NSArray<MBMenuItem *> *itemArray;
@property (nonatomic, readonly) NSInteger numberOfItems;

- (instancetype)initWithTitle:(NSString *)title;
- (void)addItem:(MBMenuItem *)item;
- (MBMenuItem *)addItemWithTitle:(NSString *)title action:(nullable SEL)action target:(nullable id)target;
- (MBMenuItem *)addItemWithTitle:(NSString *)title shortcut:(nullable NSString *)shortcut action:(nullable SEL)action target:(nullable id)target;
- (MBMenuItem *)addItemWithTitle:(NSString *)title icon:(nullable NSString *)iconName action:(nullable SEL)action target:(nullable id)target;
- (MBMenuItem *)addItemWithTitle:(NSString *)title icon:(nullable NSString *)iconName shortcut:(nullable NSString *)shortcut action:(nullable SEL)action target:(nullable id)target;
- (MBMenuItem *)addBadgeItemWithTitle:(NSString *)title
                                 icon:(NSString *)iconName
                           badgeColor:(UIColor *)badgeColor
                             subtitle:(nullable NSString *)subtitle
                               action:(nullable SEL)action
                               target:(nullable id)target;
- (void)removeAllItems;
@end

@interface MBStatusBarButton : UIButton
@property (nonatomic, weak, nullable) MBStatusItem *statusItem;
@property (nonatomic, assign) BOOL menuActive;
- (instancetype)initWithFrame:(CGRect)frame inStatusBar:(MBStatusBar *)statusBar;
@end

@interface MBStatusItem : NSObject
@property (nonatomic, readonly, weak) MBStatusBar *statusBar;
@property (nonatomic, readonly) MBStatusBarButton *button;
@property (nonatomic, assign) CGFloat length;
@property (nonatomic, strong, nullable) UIImage *image;
@property (nonatomic, copy, nullable) NSString *title;
@property (nonatomic, strong, nullable) UIView *view;
@property (nonatomic, strong, nullable) MBMenu *menu;
@property (nonatomic, weak, nullable) id target;
@property (nonatomic, nullable) SEL action;
@property (nonatomic, assign) BOOL enabled;
@property (nonatomic, weak, nullable) MBMenuExtra *menuExtra;

- (instancetype)_initInStatusBar:(MBStatusBar *)statusBar
                      withLength:(CGFloat)length
                    withPriority:(NSInteger)priority;
- (void)_adjustLength;
@end

@interface MBStatusBar : NSObject
+ (instancetype)systemStatusBar;
@property (nonatomic, readonly) NSArray<MBStatusItem *> *itemArray;
@property (nonatomic, readonly) CGFloat thickness;
@property (nonatomic, readonly) BOOL isVertical;

- (MBStatusItem *)statusItemWithLength:(CGFloat)length;
- (MBStatusItem *)_statusItemWithLength:(CGFloat)length withPriority:(NSInteger)priority;
- (void)removeStatusItem:(MBStatusItem *)item;
- (void)_removeStatusItem:(MBStatusItem *)item;
- (void)_adjustStatusItem:(nullable MBStatusItem *)item;
- (void)_menuBarThemeDidChange:(nullable id)notification;
@end

@interface MBMenuExtra : NSObject
@property (nonatomic, strong) UIView *menuExtraView;
@property (nonatomic, strong, nullable) MBMenu *menu;
@property (nonatomic, weak, nullable) MBStatusItem *statusItem;
@property (nonatomic, readonly) CGFloat length;

- (instancetype)initWithFrame:(CGRect)frame;
- (void)themeDidChange;
- (void)menuWillOpen;
- (void)setActiveHighlight:(BOOL)active;
@end

NS_ASSUME_NONNULL_END
