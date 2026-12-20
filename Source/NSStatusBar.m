#import "MBCore.h"
#import "MBTheme.h"

const CGFloat MBMenuBarHeightDefault = 24.0f;

CGFloat MBMenuBarHeight(void) {
    return MBMenuBarHeightDefault;
}

@implementation MBTheme

+ (BOOL)isDark {
    @try {
        NSSet<UIScene *> *scenes = [UIApplication sharedApplication].connectedScenes;
        for (UIScene *s in scenes) {
            if ([s isKindOfClass:[UIWindowScene class]]) {
                UIWindowScene *ws = (UIWindowScene *)s;
                if (ws.windows.firstObject) {
                    return ws.windows.firstObject.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark;
                }
            }
        }
    } @catch (NSException *ex) {}
    return [UIScreen mainScreen].traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark;
}

+ (UIColor *)menuBarTextColor {
    return [UIColor labelColor];
}

+ (UIColor *)menuBarSecondaryTextColor {
    return [UIColor secondaryLabelColor];
}

+ (UIColor *)menuBarDividerColor {
    return [UIColor separatorColor];
}

+ (UIColor *)menuHighlightColor {
    return [UIColor systemBlueColor];
}

+ (void)menuBarThemeDidChange {
    [[MBStatusBar systemStatusBar] _menuBarThemeDidChange:nil];
}

@end

static MBStatusBar *gSystemStatusBar = nil;

@interface MBStatusBar ()
@property (nonatomic, strong) NSMutableArray<MBStatusItem *> *mutableItems;
@end

@implementation MBStatusBar

+ (instancetype)systemStatusBar {
    @synchronized(self) {
        if (!gSystemStatusBar) {
            gSystemStatusBar = [[self alloc] init];
        }
    }
    return gSystemStatusBar;
}

- (instancetype)init {
    if ((self = [super init])) {
        _mutableItems = [NSMutableArray array];
    }
    return self;
}

- (NSArray<MBStatusItem *> *)itemArray {
    return [_mutableItems copy];
}

- (CGFloat)thickness {
    return MBMenuBarHeight();
}

- (BOOL)isVertical {
    return NO;
}

- (MBStatusItem *)statusItemWithLength:(CGFloat)length {
    return [self _statusItemWithLength:length withPriority:0];
}

- (MBStatusItem *)_statusItemWithLength:(CGFloat)length withPriority:(NSInteger)priority {
    MBStatusItem *it = [[MBStatusItem alloc] _initInStatusBar:self
                                                   withLength:length
                                                 withPriority:priority];
    if (it) {
        [self.mutableItems addObject:it];
        [self _adjustStatusItem:it];
    }
    return it;
}

- (void)removeStatusItem:(MBStatusItem *)item {
    [self _removeStatusItem:item];
}

- (void)_removeStatusItem:(MBStatusItem *)item {
    if (!item) return;
    [self.mutableItems removeObject:item];
    [self _adjustStatusItem:nil];
}

- (void)_adjustStatusItem:(MBStatusItem *)item {
    [[NSNotificationCenter defaultCenter] postNotificationName:@"MBStatusBarItemsDidChange" object:self];
}

- (void)_menuBarThemeDidChange:(id)n {
    for (MBStatusItem *it in self.mutableItems) {
        if (it.menuExtra) {
            [it.menuExtra themeDidChange];
        }
    }
    [[NSNotificationCenter defaultCenter] postNotificationName:@"MBMenuBarThemeDidChange" object:self];
}

@end
