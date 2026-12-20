#import "MBMenuBarView.h"
#import "MBTheme.h"
#import "MBAppMenuController.h"
#import "MBLog.h"

@interface MBMenuBarView ()
@property (nonatomic, strong) UIVisualEffectView *blurView;
@property (nonatomic, strong) UIView *glassTintView;
@property (nonatomic, strong) UIView *dividerLine;
@property (nonatomic, strong) UIButton *appleButton;
@property (nonatomic, strong) UIButton *appNameButton;
@property (nonatomic, strong) UIButton *fileButton;
@property (nonatomic, strong) UIButton *editButton;
@property (nonatomic, strong) UIButton *viewButton;
@property (nonatomic, strong) UIButton *goButton;
@property (nonatomic, strong) UIButton *windowButton;
@property (nonatomic, strong) UIButton *helpButton;
@property (nonatomic, strong) UIView *rightContainer;
@property (nonatomic, strong) MBAppMenuController *appMenu;
@property (nonatomic, copy, nullable) NSString *currentActiveTag;
@end

@implementation MBMenuBarView

- (UIButton *)_makeTopMenuButton:(NSString *)title action:(SEL)action {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
    [b setTitle:title forState:UIControlStateNormal];
    b.titleLabel.font = [UIFont systemFontOfSize:13.0f weight:UIFontWeightMedium];
    [b setTitleColor:[MBTheme menuBarTextColor] forState:UIControlStateNormal];
    b.contentEdgeInsets = UIEdgeInsetsMake(0, 9.0f, 0, 9.0f);
    b.layer.cornerRadius = 5.0f;
    b.layer.cornerCurve = kCACornerCurveContinuous;
    [b addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return b;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.backgroundColor = [UIColor clearColor];
        self.clipsToBounds = NO;

        // Authentic macOS Big Sur translucent material menu bar
        UIBlurEffect *blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterial];
        _blurView = [[UIVisualEffectView alloc] initWithEffect:blur];
        _blurView.frame = self.bounds;
        _blurView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [self addSubview:_blurView];

        _glassTintView = [[UIView alloc] initWithFrame:self.bounds];
        _glassTintView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        _glassTintView.userInteractionEnabled = NO;
        [_blurView.contentView addSubview:_glassTintView];

        _dividerLine = [[UIView alloc] initWithFrame:CGRectMake(0, frame.size.height - 0.5f, frame.size.width, 0.5f)];
        _dividerLine.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleTopMargin;
        [self addSubview:_dividerLine];

        _appMenu = [[MBAppMenuController alloc] init];

        _appleButton = [UIButton buttonWithType:UIButtonTypeCustom];
        UIImageSymbolConfiguration *symCfg = [UIImageSymbolConfiguration configurationWithPointSize:14.0f weight:UIImageSymbolWeightSemibold];
        UIImage *appleImg = [UIImage systemImageNamed:@"applelogo" withConfiguration:symCfg];
        if (appleImg) {
            [_appleButton setImage:[appleImg imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate] forState:UIControlStateNormal];
        } else {
            [_appleButton setTitle:@"" forState:UIControlStateNormal];
            _appleButton.titleLabel.font = [UIFont systemFontOfSize:14.5f weight:UIFontWeightSemibold];
        }
        _appleButton.layer.cornerRadius = 5.0f;
        _appleButton.layer.cornerCurve = kCACornerCurveContinuous;
        [_appleButton addTarget:self action:@selector(_tapAppleMenu:) forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:_appleButton];

        _appNameButton = [UIButton buttonWithType:UIButtonTypeCustom];
        [_appNameButton setTitle:@"访达" forState:UIControlStateNormal];
        _appNameButton.titleLabel.font = [UIFont systemFontOfSize:13.0f weight:UIFontWeightBold];
        _appNameButton.contentHorizontalAlignment = UIControlContentHorizontalAlignmentCenter;
        _appNameButton.contentEdgeInsets = UIEdgeInsetsMake(0, 9.0f, 0, 9.0f);
        _appNameButton.layer.cornerRadius = 5.0f;
        _appNameButton.layer.cornerCurve = kCACornerCurveContinuous;
        [_appNameButton addTarget:self action:@selector(_tapAppMenu:) forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:_appNameButton];

        _fileButton = [self _makeTopMenuButton:@"文件" action:@selector(_tapFileMenu:)];
        _editButton = [self _makeTopMenuButton:@"编辑" action:@selector(_tapEditMenu:)];
        _viewButton = [self _makeTopMenuButton:@"显示" action:@selector(_tapViewMenu:)];
        _goButton = [self _makeTopMenuButton:@"前往" action:@selector(_tapGoMenu:)];
        _windowButton = [self _makeTopMenuButton:@"窗口" action:@selector(_tapWindowMenu:)];
        _helpButton = [self _makeTopMenuButton:@"帮助" action:@selector(_tapHelpMenu:)];
        [self addSubview:_fileButton];
        [self addSubview:_editButton];
        [self addSubview:_viewButton];
        [self addSubview:_goButton];
        [self addSubview:_windowButton];
        [self addSubview:_helpButton];

        _rightContainer = [[UIView alloc] initWithFrame:CGRectZero];
        _rightContainer.backgroundColor = [UIColor clearColor];
        [self addSubview:_rightContainer];

        [self applyTheme];

        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(_handleItemsChanged:)
                                                     name:@"MBStatusBarItemsDidChange"
                                                   object:nil];
        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(_handleThemeChanged:)
                                                     name:@"MBMenuBarThemeDidChange"
                                                   object:nil];
        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(_handleStatusItemMenu:)
                                                     name:@"MBStatusItemMenuRequested"
                                                   object:nil];
    }
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat h = self.bounds.size.height;
    CGFloat w = self.bounds.size.width;
    CGFloat pillY = 1.5f;
    CGFloat pillH = h - 3.0f;
    CGFloat x = 8.0f;

    _appleButton.frame = CGRectMake(x, pillY, 34.0f, pillH);
    x = CGRectGetMaxX(_appleButton.frame) + 2.0f;

    [_appNameButton sizeToFit];
    CGFloat appW = MIN(MAX(48.0f, _appNameButton.frame.size.width + 2.0f), 156.0f);
    _appNameButton.frame = CGRectMake(x, pillY, appW, pillH);
    x = CGRectGetMaxX(_appNameButton.frame) + 2.0f;

    BOOL showExtraMenus = (w >= 720.0f);
    NSArray<UIButton *> *topBtns = @[_fileButton, _editButton, _viewButton, _goButton, _windowButton, _helpButton];
    for (UIButton *b in topBtns) {
        b.hidden = !showExtraMenus;
        if (showExtraMenus) {
            [b sizeToFit];
            CGFloat bw = MAX(38.0f, b.frame.size.width);
            b.frame = CGRectMake(x, pillY, bw, pillH);
            x = CGRectGetMaxX(b.frame) + 1.0f;
        }
    }

    CGFloat rightX = x + 6.0f;
    CGFloat rightW = MAX(0.0f, w - rightX - 8.0f);
    _rightContainer.frame = CGRectMake(rightX, 0, rightW, h);
    [self _layoutRightItems];
}

- (void)_layoutRightItems {
    NSArray<MBStatusItem *> *all = [MBStatusBar systemStatusBar].itemArray;
    CGFloat x = _rightContainer.bounds.size.width;
    CGFloat h = _rightContainer.bounds.size.height;
    for (MBStatusItem *it in all) {
        UIView *btn = it.button;
        if (!btn) continue;
        if (btn.superview != _rightContainer) {
            [btn removeFromSuperview];
            [_rightContainer addSubview:btn];
        }
        CGFloat itemW = CGRectGetWidth(btn.bounds);
        if (itemW < 22.0f) itemW = 26.0f;
        x -= itemW;
        btn.frame = CGRectMake(x, 1.5f, itemW, h - 3.0f);
        x -= 3.0f;
    }
}

- (void)reloadStatusItems {
    for (UIView *v in [_rightContainer.subviews copy]) {
        [v removeFromSuperview];
    }
    [self _layoutRightItems];
}

- (void)_styleButton:(UIButton *)btn active:(BOOL)active {
    BOOL dark = [MBTheme isDark];
    if (active) {
        btn.backgroundColor = dark
            ? [[UIColor whiteColor] colorWithAlphaComponent:0.20f]
            : [[UIColor blackColor] colorWithAlphaComponent:0.11f];
    } else {
        btn.backgroundColor = [UIColor clearColor];
    }
    UIColor *fg = [MBTheme menuBarTextColor];
    btn.tintColor = fg;
    [btn setTitleColor:fg forState:UIControlStateNormal];
}

- (void)setActiveMenuTag:(NSString *)tag {
    _currentActiveTag = [tag copy];
    [self _styleButton:_appleButton active:[tag isEqualToString:@"apple"]];
    [self _styleButton:_appNameButton active:[tag isEqualToString:@"app"]];
    [self _styleButton:_fileButton active:[tag isEqualToString:@"file"]];
    [self _styleButton:_editButton active:[tag isEqualToString:@"edit"]];
    [self _styleButton:_viewButton active:[tag isEqualToString:@"view"]];
    [self _styleButton:_goButton active:[tag isEqualToString:@"go"]];
    [self _styleButton:_windowButton active:[tag isEqualToString:@"window"]];
    [self _styleButton:_helpButton active:[tag isEqualToString:@"help"]];

    for (MBStatusItem *it in [MBStatusBar systemStatusBar].itemArray) {
        NSString *itemTag = [NSString stringWithFormat:@"item_%p", it];
        it.button.menuActive = [tag isEqualToString:itemTag];
    }
}

- (void)applyTheme {
    BOOL dark = [MBTheme isDark];
    _glassTintView.backgroundColor = dark
        ? [UIColor colorWithWhite:0.10f alpha:0.22f]
        : [UIColor colorWithWhite:1.00f alpha:0.20f];
    _dividerLine.backgroundColor = dark
        ? [[UIColor whiteColor] colorWithAlphaComponent:0.08f]
        : [[UIColor blackColor] colorWithAlphaComponent:0.08f];
    [self setActiveMenuTag:_currentActiveTag];
    [self _layoutRightItems];
}

- (void)updateFrontmostApplication:(NSString *)bundleID displayName:(NSString *)name {
    NSString *title = (name.length > 0) ? name : @"访达";
    [_appMenu setFrontmostApplication:bundleID name:title];
    if (![[_appNameButton titleForState:UIControlStateNormal] isEqualToString:title]) {
        [_appNameButton setTitle:title forState:UIControlStateNormal];
        [self setNeedsLayout];
    }
}

- (void)_handleItemsChanged:(NSNotification *)n {
    [self setNeedsLayout];
    [self _layoutRightItems];
}

- (void)_handleThemeChanged:(NSNotification *)n {
    [self applyTheme];
}

- (void)_tapAppleMenu:(UIButton *)sender {
    if (self.delegate) [self.delegate menuBarView:self didRequestMenu:[_appMenu buildAppleMenu] fromSourceRect:sender.frame tag:@"apple"];
}
- (void)_tapAppMenu:(UIButton *)sender {
    if (self.delegate) [self.delegate menuBarView:self didRequestMenu:[_appMenu buildAppMenu] fromSourceRect:sender.frame tag:@"app"];
}
- (void)_tapFileMenu:(UIButton *)sender {
    if (self.delegate) [self.delegate menuBarView:self didRequestMenu:[_appMenu buildFileMenu] fromSourceRect:sender.frame tag:@"file"];
}
- (void)_tapEditMenu:(UIButton *)sender {
    if (self.delegate) [self.delegate menuBarView:self didRequestMenu:[_appMenu buildEditMenu] fromSourceRect:sender.frame tag:@"edit"];
}
- (void)_tapViewMenu:(UIButton *)sender {
    if (self.delegate) [self.delegate menuBarView:self didRequestMenu:[_appMenu buildViewMenu] fromSourceRect:sender.frame tag:@"view"];
}
- (void)_tapGoMenu:(UIButton *)sender {
    if (self.delegate) [self.delegate menuBarView:self didRequestMenu:[_appMenu buildGoMenu] fromSourceRect:sender.frame tag:@"go"];
}
- (void)_tapWindowMenu:(UIButton *)sender {
    if (self.delegate) [self.delegate menuBarView:self didRequestMenu:[_appMenu buildWindowMenu] fromSourceRect:sender.frame tag:@"window"];
}
- (void)_tapHelpMenu:(UIButton *)sender {
    if (self.delegate) [self.delegate menuBarView:self didRequestMenu:[_appMenu buildHelpMenu] fromSourceRect:sender.frame tag:@"help"];
}

- (void)_handleStatusItemMenu:(NSNotification *)n {
    MBStatusItem *item = n.object;
    if (![item isKindOfClass:[MBStatusItem class]] || !item.menu) return;
    if (self.delegate) {
        CGRect rectInBar = [item.button.superview convertRect:item.button.frame toView:self];
        NSString *tag = [NSString stringWithFormat:@"item_%p", item];
        [self.delegate menuBarView:self didRequestMenu:item.menu fromSourceRect:rectInBar tag:tag];
    }
}

@end
