#import "MBCore.h"

@implementation MBMenuItem

+ (instancetype)separatorItem {
    MBMenuItem *it = [[self alloc] init];
    it.separator = YES;
    it.enabled = NO;
    return it;
}

+ (instancetype)headerItemWithTitle:(NSString *)title {
    MBMenuItem *it = [[self alloc] init];
    it.title = [title copy] ?: @"";
    it.isHeader = YES;
    it.enabled = NO;
    return it;
}

+ (instancetype)itemWithCustomView:(UIView *)view height:(CGFloat)height {
    MBMenuItem *it = [[self alloc] init];
    it.customView = view;
    it.customHeight = height;
    it.enabled = YES;
    return it;
}

- (instancetype)init {
    if ((self = [super init])) {
        _title = @"";
        _enabled = YES;
    }
    return self;
}

- (instancetype)initWithTitle:(NSString *)title action:(SEL)action target:(id)target {
    if ((self = [self init])) {
        _title = [title copy] ?: @"";
        _action = action;
        _target = target;
    }
    return self;
}

@end

@interface MBMenu ()
@property (nonatomic, strong) NSMutableArray<MBMenuItem *> *mutableItems;
@end

@implementation MBMenu

- (instancetype)initWithTitle:(NSString *)title {
    if ((self = [super init])) {
        _title = [title copy] ?: @"";
        _mutableItems = [NSMutableArray array];
    }
    return self;
}

- (NSArray<MBMenuItem *> *)itemArray {
    return [_mutableItems copy];
}

- (NSInteger)numberOfItems {
    return (NSInteger)_mutableItems.count;
}

- (void)addItem:(MBMenuItem *)item {
    if (item) [_mutableItems addObject:item];
}

- (MBMenuItem *)addItemWithTitle:(NSString *)title action:(SEL)action target:(id)target {
    MBMenuItem *it = [[MBMenuItem alloc] initWithTitle:title action:action target:target];
    [self addItem:it];
    return it;
}

- (MBMenuItem *)addItemWithTitle:(NSString *)title shortcut:(NSString *)shortcut action:(SEL)action target:(id)target {
    MBMenuItem *it = [[MBMenuItem alloc] initWithTitle:title action:action target:target];
    it.keyEquivalent = shortcut;
    [self addItem:it];
    return it;
}

- (MBMenuItem *)addItemWithTitle:(NSString *)title icon:(NSString *)iconName action:(SEL)action target:(id)target {
    MBMenuItem *it = [[MBMenuItem alloc] initWithTitle:title action:action target:target];
    it.iconName = iconName;
    [self addItem:it];
    return it;
}

- (MBMenuItem *)addItemWithTitle:(NSString *)title icon:(NSString *)iconName shortcut:(NSString *)shortcut action:(SEL)action target:(id)target {
    MBMenuItem *it = [[MBMenuItem alloc] initWithTitle:title action:action target:target];
    it.iconName = iconName;
    it.keyEquivalent = shortcut;
    [self addItem:it];
    return it;
}

- (MBMenuItem *)addBadgeItemWithTitle:(NSString *)title
                                 icon:(NSString *)iconName
                           badgeColor:(UIColor *)badgeColor
                             subtitle:(NSString *)subtitle
                               action:(SEL)action
                               target:(id)target {
    MBMenuItem *it = [[MBMenuItem alloc] initWithTitle:title action:action target:target];
    it.iconName = iconName;
    it.iconBadgeColor = badgeColor;
    it.subtitle = subtitle;
    [self addItem:it];
    return it;
}

- (void)removeAllItems {
    [_mutableItems removeAllObjects];
}

@end
