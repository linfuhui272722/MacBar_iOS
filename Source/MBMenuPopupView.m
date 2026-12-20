#import "MBMenuPopupView.h"
#import "MBTheme.h"

@interface MBBigSurMenuRow : UIControl
@property (nonatomic, strong) MBMenuItem *menuItem;
@property (nonatomic, strong) UIView *highlightPill;
@property (nonatomic, strong, nullable) UILabel *checkLabel;
@property (nonatomic, strong, nullable) UIView *badgeCircle;
@property (nonatomic, strong, nullable) UIImageView *iconView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong, nullable) UILabel *subtitleLabel;
@property (nonatomic, strong, nullable) UILabel *shortcutLabel;
@property (nonatomic, strong, nullable) UIImageView *trailingIconView;
@end

@implementation MBBigSurMenuRow

- (instancetype)initWithItem:(MBMenuItem *)item width:(CGFloat)width height:(CGFloat)height hasCheckGutter:(BOOL)hasCheckGutter {
    if ((self = [super initWithFrame:CGRectMake(0, 0, width, height)])) {
        _menuItem = item;
        self.backgroundColor = [UIColor clearColor];
        self.enabled = item.enabled && !item.isHeader && !item.separator;

        // Authentic macOS Big Sur inset rounded blue selection pill
        _highlightPill = [[UIView alloc] initWithFrame:CGRectMake(5.0f, 1.0f, width - 10.0f, height - 2.0f)];
        _highlightPill.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        _highlightPill.backgroundColor = MBBigSurAccentBlue();
        _highlightPill.layer.cornerRadius = item.iconBadgeColor ? 7.0f : 5.5f;
        _highlightPill.layer.cornerCurve = kCACornerCurveContinuous;
        _highlightPill.userInteractionEnabled = NO;
        _highlightPill.hidden = YES;
        [self addSubview:_highlightPill];

        CGFloat rightX = width - 14.0f;

        if (item.trailingIconName.length > 0) {
            UIImageSymbolConfiguration *tCfg = [UIImageSymbolConfiguration configurationWithPointSize:12.0f weight:UIImageSymbolWeightMedium];
            UIImage *tImg = [UIImage systemImageNamed:item.trailingIconName withConfiguration:tCfg];
            if (tImg) {
                _trailingIconView = [[UIImageView alloc] initWithFrame:CGRectMake(rightX - 16.0f, (height - 16.0f) * 0.5f, 16.0f, 16.0f)];
                _trailingIconView.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
                _trailingIconView.contentMode = UIViewContentModeScaleAspectFit;
                _trailingIconView.image = [tImg imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
                _trailingIconView.userInteractionEnabled = NO;
                [self addSubview:_trailingIconView];
                rightX -= 22.0f;
            }
        }

        if (item.keyEquivalent.length > 0) {
            UIFont *sf = [UIFont systemFontOfSize:12.5f weight:UIFontWeightRegular];
            CGFloat sw = ceil([item.keyEquivalent sizeWithAttributes:@{NSFontAttributeName: sf}].width) + 6.0f;
            _shortcutLabel = [[UILabel alloc] initWithFrame:CGRectMake(rightX - sw, 0, sw, height)];
            _shortcutLabel.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleHeight;
            _shortcutLabel.font = sf;
            _shortcutLabel.textAlignment = NSTextAlignmentRight;
            _shortcutLabel.text = item.keyEquivalent;
            _shortcutLabel.userInteractionEnabled = NO;
            [self addSubview:_shortcutLabel];
            rightX -= (sw + 6.0f);
        }

        CGFloat leftX = 14.0f;

        if (item.iconBadgeColor != nil) {
            // Authentic macOS Big Sur Control Center circular icon badge (26x26)
            CGFloat badgeSz = 26.0f;
            _badgeCircle = [[UIView alloc] initWithFrame:CGRectMake(12.0f, (height - badgeSz) * 0.5f, badgeSz, badgeSz)];
            _badgeCircle.backgroundColor = item.iconBadgeColor;
            _badgeCircle.layer.cornerRadius = badgeSz * 0.5f;
            _badgeCircle.userInteractionEnabled = NO;
            [self addSubview:_badgeCircle];

            if (item.iconName.length > 0) {
                UIImageSymbolConfiguration *bCfg = [UIImageSymbolConfiguration configurationWithPointSize:12.5f weight:UIImageSymbolWeightSemibold];
                UIImage *bImg = [UIImage systemImageNamed:item.iconName withConfiguration:bCfg];
                _iconView = [[UIImageView alloc] initWithFrame:CGRectMake(4.0f, 4.0f, badgeSz - 8.0f, badgeSz - 8.0f)];
                _iconView.contentMode = UIViewContentModeScaleAspectFit;
                _iconView.image = [bImg imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
                _iconView.tintColor = [UIColor whiteColor];
                _iconView.userInteractionEnabled = NO;
                [_badgeCircle addSubview:_iconView];
            }
            leftX = 12.0f + badgeSz + 10.0f;

            if (item.subtitle.length > 0) {
                _titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(leftX, 3.0f, MAX(20.0f, rightX - leftX), 17.0f)];
                _titleLabel.autoresizingMask = UIViewAutoresizingFlexibleWidth;
                _titleLabel.font = [UIFont systemFontOfSize:13.0f weight:UIFontWeightMedium];
                _titleLabel.text = item.title;
                _titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
                _titleLabel.userInteractionEnabled = NO;
                [self addSubview:_titleLabel];

                _subtitleLabel = [[UILabel alloc] initWithFrame:CGRectMake(leftX, 19.0f, MAX(20.0f, rightX - leftX), 14.0f)];
                _subtitleLabel.autoresizingMask = UIViewAutoresizingFlexibleWidth;
                _subtitleLabel.font = [UIFont systemFontOfSize:11.0f weight:UIFontWeightRegular];
                _subtitleLabel.text = item.subtitle;
                _subtitleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
                _subtitleLabel.userInteractionEnabled = NO;
                [self addSubview:_subtitleLabel];
            } else {
                _titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(leftX, 0, MAX(20.0f, rightX - leftX), height)];
                _titleLabel.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
                _titleLabel.font = [UIFont systemFontOfSize:13.5f weight:UIFontWeightRegular];
                _titleLabel.text = item.title;
                _titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
                _titleLabel.userInteractionEnabled = NO;
                [self addSubview:_titleLabel];
            }
        } else {
            // Standard macOS Big Sur menu row with optional checkmark gutter + crisp SF Symbol icon
            if (!item.isHeader && hasCheckGutter) {
                _checkLabel = [[UILabel alloc] initWithFrame:CGRectMake(8.0f, 0, 14.0f, height)];
                _checkLabel.font = [UIFont systemFontOfSize:12.0f weight:UIFontWeightSemibold];
                _checkLabel.textAlignment = NSTextAlignmentCenter;
                _checkLabel.text = (item.state == 1) ? @"✓" : @"";
                _checkLabel.userInteractionEnabled = NO;
                [self addSubview:_checkLabel];
                leftX = 23.0f;
            } else {
                leftX = 14.0f;
            }

            UIImage *rowImg = item.image;
            if (!rowImg && item.iconName.length > 0) {
                UIImageSymbolConfiguration *iCfg = [UIImageSymbolConfiguration configurationWithPointSize:13.5f weight:UIImageSymbolWeightRegular];
                rowImg = [UIImage systemImageNamed:item.iconName withConfiguration:iCfg];
            }
            if (rowImg && !item.isHeader) {
                _iconView = [[UIImageView alloc] initWithFrame:CGRectMake(leftX, (height - 17.0f) * 0.5f, 17.0f, 17.0f)];
                _iconView.contentMode = UIViewContentModeScaleAspectFit;
                _iconView.image = [rowImg imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
                _iconView.userInteractionEnabled = NO;
                [self addSubview:_iconView];
                leftX += 24.0f;
            }

            if (item.subtitle.length > 0 && !item.isHeader) {
                UIFont *subF = [UIFont systemFontOfSize:11.5f weight:UIFontWeightRegular];
                CGFloat subW = ceil([item.subtitle sizeWithAttributes:@{NSFontAttributeName: subF}].width) + 4.0f;
                _subtitleLabel = [[UILabel alloc] initWithFrame:CGRectMake(rightX - subW, 0, subW, height)];
                _subtitleLabel.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleHeight;
                _subtitleLabel.font = subF;
                _subtitleLabel.textAlignment = NSTextAlignmentRight;
                _subtitleLabel.text = item.subtitle;
                _subtitleLabel.userInteractionEnabled = NO;
                [self addSubview:_subtitleLabel];
                rightX -= (subW + 6.0f);
            }

            _titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(leftX, 0, MAX(20.0f, rightX - leftX), height)];
            _titleLabel.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
            _titleLabel.font = item.isHeader
                ? [UIFont systemFontOfSize:11.5f weight:UIFontWeightSemibold]
                : [UIFont systemFontOfSize:13.5f weight:UIFontWeightRegular];
            _titleLabel.text = item.title;
            _titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
            _titleLabel.userInteractionEnabled = NO;
            [self addSubview:_titleLabel];
        }

        [self _applyColors:NO];
    }
    return self;
}

- (void)_applyColors:(BOOL)hi {
    _highlightPill.hidden = !hi;
    if (hi) {
        _titleLabel.textColor = [UIColor whiteColor];
        _subtitleLabel.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.85f];
        _checkLabel.textColor = [UIColor whiteColor];
        _shortcutLabel.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.88f];
        _trailingIconView.tintColor = [UIColor whiteColor];
        if (!_badgeCircle) {
            _iconView.tintColor = [UIColor whiteColor];
        }
    } else if (_menuItem.isHeader) {
        _titleLabel.textColor = [MBTheme menuBarSecondaryTextColor];
    } else if (_menuItem.enabled) {
        _titleLabel.textColor = [MBTheme menuBarTextColor];
        _subtitleLabel.textColor = [MBTheme menuBarSecondaryTextColor];
        _checkLabel.textColor = [MBTheme menuBarTextColor];
        _shortcutLabel.textColor = [MBTheme menuBarSecondaryTextColor];
        _trailingIconView.tintColor = [MBTheme menuBarSecondaryTextColor];
        if (!_badgeCircle) {
            _iconView.tintColor = [MBTheme menuBarTextColor];
        }
    } else {
        _titleLabel.textColor = [MBTheme menuBarSecondaryTextColor];
        _subtitleLabel.textColor = [MBTheme menuBarSecondaryTextColor];
        _checkLabel.textColor = [MBTheme menuBarSecondaryTextColor];
        _shortcutLabel.textColor = [MBTheme menuBarSecondaryTextColor];
        _trailingIconView.tintColor = [MBTheme menuBarSecondaryTextColor];
        if (!_badgeCircle) {
            _iconView.tintColor = [MBTheme menuBarSecondaryTextColor];
        }
    }
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    if (self.enabled) [self _applyColors:highlighted];
}

- (void)setSelected:(BOOL)selected {
    [super setSelected:selected];
    if (self.enabled) [self _applyColors:selected];
}

@end

@interface MBMenuPopupView ()
@property (nonatomic, strong) MBMenu *menu;
@property (nonatomic, strong) UIVisualEffectView *blurView;
@property (nonatomic, strong) UIView *tintOverlay;
@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) NSMutableArray<UIView *> *rowViews;
@property (nonatomic, strong, nullable) MBMenuItem *pendingActionItem;
@property (nonatomic, assign) BOOL isDismissing;
@property (nonatomic, assign) CGFloat cornerRadiusValue;
@end

@implementation MBMenuPopupView

- (instancetype)initWithMenu:(MBMenu *)menu {
    if ((self = [super initWithFrame:CGRectZero])) {
        _menu = menu;
        _rowViews = [NSMutableArray array];
        _cornerRadiusValue = menu.popoverStyle ? 13.0f : 10.0f;
        self.backgroundColor = [UIColor clearColor];

        // Authentic macOS Big Sur soft wide floating shadow
        BOOL dark = [MBTheme isDark];
        self.layer.shadowColor = [UIColor blackColor].CGColor;
        self.layer.shadowOpacity = dark ? 0.50f : 0.24f;
        self.layer.shadowRadius = 22.0f;
        self.layer.shadowOffset = CGSizeMake(0, 10.0f);

        // Authentic macOS Big Sur vibrancy material with ALL 4 continuous squircle corners
        UIBlurEffect *blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterial];
        _blurView = [[UIVisualEffectView alloc] initWithEffect:blur];
        _blurView.layer.cornerRadius = _cornerRadiusValue;
        _blurView.layer.cornerCurve = kCACornerCurveContinuous;
        _blurView.layer.masksToBounds = YES;
        _blurView.layer.borderWidth = 0.5f;
        _blurView.layer.borderColor = dark
            ? [[UIColor whiteColor] colorWithAlphaComponent:0.18f].CGColor
            : [[UIColor blackColor] colorWithAlphaComponent:0.12f].CGColor;
        [self addSubview:_blurView];

        _tintOverlay = [[UIView alloc] initWithFrame:CGRectZero];
        _tintOverlay.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        _tintOverlay.backgroundColor = dark
            ? [UIColor colorWithWhite:0.14f alpha:0.20f]
            : [UIColor colorWithWhite:1.00f alpha:0.18f];
        _tintOverlay.userInteractionEnabled = NO;
        [_blurView.contentView addSubview:_tintOverlay];

        _scrollView = [[UIScrollView alloc] initWithFrame:CGRectZero];
        _scrollView.backgroundColor = [UIColor clearColor];
        _scrollView.showsVerticalScrollIndicator = YES;
        _scrollView.alwaysBounceVertical = NO;
        _scrollView.delaysContentTouches = NO;
        [_blurView.contentView addSubview:_scrollView];
    }
    return self;
}

- (BOOL)_menuNeedsCheckGutter {
    for (MBMenuItem *it in _menu.itemArray) {
        if (!it.iconBadgeColor && it.state == 1) return YES;
    }
    return NO;
}

- (CGSize)preferredSizeForMaxWidth:(CGFloat)maxWidth {
    CGFloat w = _menu.popoverStyle ? 272.0f : 232.0f;
    CGFloat h = 12.0f; // 6pt top + 6pt bottom Big Sur padding
    UIFont *titleFont = [UIFont systemFontOfSize:13.5f weight:UIFontWeightRegular];
    UIFont *shortFont = [UIFont systemFontOfSize:12.5f weight:UIFontWeightRegular];
    BOOL checkGutter = [self _menuNeedsCheckGutter];

    for (MBMenuItem *item in _menu.itemArray) {
        if (item.separator) {
            h += 10.0f;
        } else if (item.customView) {
            h += (item.customHeight > 0 ? item.customHeight : 44.0f);
            w = MAX(w, 272.0f);
        } else if (item.isHeader) {
            h += 22.0f;
        } else if (item.iconBadgeColor != nil) {
            h += 36.0f;
            CGFloat needed = 52.0f + 24.0f;
            if (item.title.length > 0) {
                needed += ceil([item.title sizeWithAttributes:@{NSFontAttributeName: titleFont}].width);
            }
            if (item.trailingIconName.length > 0) needed += 24.0f;
            if (needed > w) w = needed;
        } else {
            h += 28.0f;
            CGFloat needed = (checkGutter ? 24.0f : 14.0f) + 16.0f;
            if (item.iconName.length > 0 || item.image != nil) needed += 24.0f;
            if (item.title.length > 0) {
                needed += ceil([item.title sizeWithAttributes:@{NSFontAttributeName: titleFont}].width);
            }
            if (item.keyEquivalent.length > 0) {
                needed += 20.0f + ceil([item.keyEquivalent sizeWithAttributes:@{NSFontAttributeName: shortFont}].width);
            }
            if (item.subtitle.length > 0) {
                needed += 14.0f + ceil([item.subtitle sizeWithAttributes:@{NSFontAttributeName: shortFont}].width);
            }
            if (needed > w) w = needed;
        }
    }
    w = MIN(w, MIN(maxWidth, 304.0f));
    CGFloat maxH = [UIScreen mainScreen].bounds.size.height - 56.0f;
    CGFloat clampedH = MIN(h, maxH);
    return CGSizeMake(ceil(w), ceil(clampedH));
}

- (void)_rebuildRowsForWidth:(CGFloat)width {
    for (UIView *v in _rowViews) [v removeFromSuperview];
    [_rowViews removeAllObjects];

    BOOL dark = [MBTheme isDark];
    UIColor *sepColor = dark
        ? [[UIColor whiteColor] colorWithAlphaComponent:0.13f]
        : [[UIColor blackColor] colorWithAlphaComponent:0.10f];
    BOOL checkGutter = [self _menuNeedsCheckGutter];

    CGFloat y = 6.0f;
    for (MBMenuItem *item in _menu.itemArray) {
        if (item.separator) {
            UIView *wrap = [[UIView alloc] initWithFrame:CGRectMake(0, y, width, 10.0f)];
            // Authentic macOS Big Sur inset horizontal separator
            UIView *line = [[UIView alloc] initWithFrame:CGRectMake(14.0f, 4.5f, width - 28.0f, 0.5f)];
            line.backgroundColor = sepColor;
            [wrap addSubview:line];
            [_scrollView addSubview:wrap];
            [_rowViews addObject:wrap];
            y += 10.0f;
        } else if (item.customView) {
            CGFloat ch = (item.customHeight > 0 ? item.customHeight : 44.0f);
            UIView *wrap = [[UIView alloc] initWithFrame:CGRectMake(0, y, width, ch)];
            [item.customView removeFromSuperview];
            item.customView.frame = CGRectMake(14.0f, 0, MAX(10.0f, width - 28.0f), ch);
            item.customView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
            [wrap addSubview:item.customView];
            [_scrollView addSubview:wrap];
            [_rowViews addObject:wrap];
            y += ch;
        } else {
            CGFloat rh = item.isHeader ? 22.0f : (item.iconBadgeColor ? 36.0f : 28.0f);
            MBBigSurMenuRow *row = [[MBBigSurMenuRow alloc] initWithItem:item width:width height:rh hasCheckGutter:checkGutter];
            row.frame = CGRectMake(0, y, width, rh);
            if (row.enabled) {
                [row addTarget:self action:@selector(_rowTapped:) forControlEvents:UIControlEventTouchUpInside];
            }
            [_scrollView addSubview:row];
            [_rowViews addObject:row];
            y += rh;
        }
    }
    y += 6.0f;
    _scrollView.contentSize = CGSizeMake(width, y);
    _scrollView.scrollEnabled = (y > self.bounds.size.height + 1.0f);
}

- (void)layoutSubviews {
    [super layoutSubviews];
    _blurView.frame = self.bounds;
    _tintOverlay.frame = _blurView.contentView.bounds;
    _scrollView.frame = _blurView.contentView.bounds;
    if (_rowViews.count == 0 && self.bounds.size.width > 10.0f) {
        [self _rebuildRowsForWidth:self.bounds.size.width];
    }
    self.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:self.bounds cornerRadius:_cornerRadiusValue].CGPath;
}

#pragma mark - Smooth macOS Big Sur Fade + Scale Animations (Zero Blocks)

- (void)presentAnimated {
    self.alpha = 0.0f;
    self.transform = CGAffineTransformConcat(CGAffineTransformMakeScale(0.985f, 0.985f),
                                             CGAffineTransformMakeTranslation(0, -4.0f));
    [UIView beginAnimations:@"MBMenuOpen" context:NULL];
    [UIView setAnimationDuration:0.14];
    [UIView setAnimationCurve:UIViewAnimationCurveEaseOut];
    self.alpha = 1.0f;
    self.transform = CGAffineTransformIdentity;
    [UIView commitAnimations];
}

- (void)dismissAnimated {
    if (self.isDismissing) return;
    self.isDismissing = YES;
    self.userInteractionEnabled = NO;
    [UIView beginAnimations:@"MBMenuClose" context:NULL];
    [UIView setAnimationDuration:0.14];
    [UIView setAnimationCurve:UIViewAnimationCurveEaseIn];
    [UIView setAnimationDelegate:self];
    [UIView setAnimationDidStopSelector:@selector(_didFinishDismissAnimation:finished:context:)];
    self.alpha = 0.0f;
    [UIView commitAnimations];
}

- (void)_didFinishDismissAnimation:(NSString *)animID finished:(NSNumber *)finished context:(void *)ctx {
    [self removeFromSuperview];
}

#pragma mark - macOS Click Flash & Action Dispatch

- (void)_rowTapped:(MBBigSurMenuRow *)row {
    if (self.isDismissing) return;
    MBMenuItem *item = row.menuItem;
    if (!item || !item.enabled) return;

    row.selected = YES;
    self.pendingActionItem = item;
    [self performSelector:@selector(_flashOffRow:) withObject:row afterDelay:0.05];
}

- (void)_flashOffRow:(MBBigSurMenuRow *)row {
    row.selected = NO;
    [self performSelector:@selector(_flashOnAndFire:) withObject:row afterDelay:0.04];
}

- (void)_flashOnAndFire:(MBBigSurMenuRow *)row {
    row.selected = YES;
    MBMenuItem *item = self.pendingActionItem;
    self.pendingActionItem = nil;
    id target = item.target;
    SEL action = item.action;

    if (self.delegate) {
        [self.delegate menuPopupDidRequestDismiss:self];
    }
    if (target && action && [target respondsToSelector:action]) {
        [target performSelector:action withObject:item afterDelay:0.02];
    }
}

@end
