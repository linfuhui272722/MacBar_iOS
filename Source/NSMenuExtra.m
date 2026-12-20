#import "MBCore.h"

@implementation MBMenuExtra

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super init])) {
        CGRect f = frame;
        if (f.size.height <= 0) f.size.height = MBMenuBarHeight();
        if (f.size.width <= 0) f.size.width = 24.0f;
        _menuExtraView = [[UIView alloc] initWithFrame:f];
        _menuExtraView.backgroundColor = [UIColor clearColor];
    }
    return self;
}

- (CGFloat)length {
    return CGRectGetWidth(_menuExtraView.bounds);
}

- (void)themeDidChange {}
- (void)menuWillOpen {}
- (void)setActiveHighlight:(BOOL)active {}

@end
