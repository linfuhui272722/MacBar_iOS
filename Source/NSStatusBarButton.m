#import "MBCore.h"
#import "MBTheme.h"

@implementation MBStatusBarButton

- (instancetype)initWithFrame:(CGRect)frame inStatusBar:(MBStatusBar *)statusBar {
    if ((self = [super initWithFrame:frame])) {
        self.backgroundColor = [UIColor clearColor];
        self.layer.cornerRadius = 5.0f;
        self.layer.cornerCurve = kCACornerCurveContinuous;
        self.layer.masksToBounds = YES;
        [self setTitleColor:[MBTheme menuBarTextColor] forState:UIControlStateNormal];
        self.tintColor = [MBTheme menuBarTextColor];
    }
    return self;
}

- (void)_updateAppearance {
    BOOL on = self.menuActive || self.highlighted;
    BOOL dark = [MBTheme isDark];
    // Authentic macOS Big Sur frosted rounded highlight pill on menu bar
    if (on) {
        self.backgroundColor = dark
            ? [[UIColor whiteColor] colorWithAlphaComponent:0.20f]
            : [[UIColor blackColor] colorWithAlphaComponent:0.11f];
    } else {
        self.backgroundColor = [UIColor clearColor];
    }
    UIColor *fg = [MBTheme menuBarTextColor];
    self.tintColor = fg;
    [self setTitleColor:fg forState:UIControlStateNormal];
    if (self.statusItem && self.statusItem.menuExtra) {
        [self.statusItem.menuExtra setActiveHighlight:NO];
    }
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    [self _updateAppearance];
}

- (void)setMenuActive:(BOOL)menuActive {
    _menuActive = menuActive;
    [self _updateAppearance];
}

@end
