#import "MBSystemWindow.h"
#import "MBCore.h"
#import "MBTheme.h"
#import "MBPrivateDecls.h"
#import "MBMenuBarController.h"
#include <sys/sysctl.h>
#include <sys/mount.h>
#include <ifaddrs.h>
#include <arpa/inet.h>
#include <net/if.h>
#include <dlfcn.h>
#include <math.h>

#pragma mark - macOS Big Sur Circular Emblem View

@interface MBBigSurEmblemView : UIView
@end

@implementation MBBigSurEmblemView

- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx) return;

    CGRect outer = CGRectInset(rect, 4.0f, 4.0f);
    CGRect inner = CGRectInset(outer, 4.5f, 4.5f);

    // Outer white ring with soft shadow
    CGContextSaveGState(ctx);
    CGContextSetShadowWithColor(ctx, CGSizeMake(0, 4.0f), 10.0f, [[UIColor blackColor] colorWithAlphaComponent:0.28f].CGColor);
    [[UIColor colorWithWhite:1.0f alpha:0.92f] setFill];
    CGContextFillEllipseInRect(ctx, outer);
    CGContextRestoreGState(ctx);

    // Clip to inner circle for Big Sur multi-color abstract wave gradient
    CGContextSaveGState(ctx);
    CGContextAddEllipseInRect(ctx, inner);
    CGContextClip(ctx);

    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGFloat locs[4] = {0.0f, 0.35f, 0.72f, 1.0f};
    CGFloat comps[16] = {
        0.99f, 0.42f, 0.44f, 1.0f, // warm coral
        0.74f, 0.30f, 0.78f, 1.0f, // Big Sur magenta-violet
        0.21f, 0.46f, 0.94f, 1.0f, // royal ocean blue
        0.10f, 0.76f, 0.94f, 1.0f  // bright cyan
    };
    CGGradientRef grad = CGGradientCreateWithColorComponents(cs, comps, locs, 4);
    CGContextDrawLinearGradient(ctx, grad,
                                CGPointMake(CGRectGetMinX(inner), CGRectGetMinY(inner)),
                                CGPointMake(CGRectGetMaxX(inner), CGRectGetMaxY(inner)), 0);
    CGGradientRelease(grad);

    // Layered Big Sur translucent wave ribbons
    UIBezierPath *w1 = [UIBezierPath bezierPath];
    [w1 moveToPoint:CGPointMake(CGRectGetMinX(inner) - 6.0f, CGRectGetMidY(inner) + 12.0f)];
    [w1 addCurveToPoint:CGPointMake(CGRectGetMaxX(inner) + 6.0f, CGRectGetMidY(inner) - 18.0f)
          controlPoint1:CGPointMake(CGRectGetMidX(inner) - 18.0f, CGRectGetMidY(inner) - 34.0f)
          controlPoint2:CGPointMake(CGRectGetMidX(inner) + 22.0f, CGRectGetMidY(inner) + 28.0f)];
    [w1 addLineToPoint:CGPointMake(CGRectGetMaxX(inner) + 6.0f, CGRectGetMaxY(inner) + 6.0f)];
    [w1 addLineToPoint:CGPointMake(CGRectGetMinX(inner) - 6.0f, CGRectGetMaxY(inner) + 6.0f)];
    [w1 closePath];
    [[UIColor colorWithRed:0.10f green:0.20f blue:0.65f alpha:0.35f] setFill];
    [w1 fill];

    UIBezierPath *w2 = [UIBezierPath bezierPath];
    [w2 moveToPoint:CGPointMake(CGRectGetMinX(inner) - 6.0f, CGRectGetMidY(inner) + 26.0f)];
    [w2 addCurveToPoint:CGPointMake(CGRectGetMaxX(inner) + 6.0f, CGRectGetMidY(inner) + 8.0f)
          controlPoint1:CGPointMake(CGRectGetMidX(inner) - 10.0f, CGRectGetMidY(inner) + 4.0f)
          controlPoint2:CGPointMake(CGRectGetMidX(inner) + 26.0f, CGRectGetMidY(inner) + 38.0f)];
    [w2 addLineToPoint:CGPointMake(CGRectGetMaxX(inner) + 6.0f, CGRectGetMaxY(inner) + 6.0f)];
    [w2 addLineToPoint:CGPointMake(CGRectGetMinX(inner) - 6.0f, CGRectGetMaxY(inner) + 6.0f)];
    [w2 closePath];
    [[UIColor colorWithRed:1.0f green:0.82f blue:0.38f alpha:0.36f] setFill];
    [w2 fill];

    // Top glossy highlight arc
    CGFloat glossComps[8] = {1.0f, 1.0f, 1.0f, 0.34f, 1.0f, 1.0f, 1.0f, 0.0f};
    CGGradientRef gloss = CGGradientCreateWithColorComponents(cs, glossComps, NULL, 2);
    CGContextDrawLinearGradient(ctx, gloss,
                                CGPointMake(CGRectGetMidX(inner), CGRectGetMinY(inner)),
                                CGPointMake(CGRectGetMidX(inner), CGRectGetMidY(inner) + 8.0f), 0);
    CGGradientRelease(gloss);
    CGColorSpaceRelease(cs);

    CGContextRestoreGState(ctx);
}

@end

#pragma mark - Preference Tile Button (Big Sur Squircle Icon)

@interface MBPrefTileButton : UIControl
@property (nonatomic, copy) NSString *paneKey;
@property (nonatomic, strong) UIView *iconBox;
@end

@implementation MBPrefTileButton

- (instancetype)initWithTitle:(NSString *)title icon:(NSString *)sym color:(UIColor *)color paneKey:(NSString *)paneKey {
    if ((self = [super initWithFrame:CGRectMake(0, 0, 110.0f, 88.0f)])) {
        _paneKey = [paneKey copy];
        self.backgroundColor = [UIColor clearColor];

        _iconBox = [[UIView alloc] initWithFrame:CGRectMake(29.0f, 6.0f, 52.0f, 52.0f)];
        _iconBox.backgroundColor = color;
        _iconBox.layer.cornerRadius = 13.0f;
        _iconBox.layer.cornerCurve = kCACornerCurveContinuous;
        _iconBox.layer.shadowColor = [UIColor blackColor].CGColor;
        _iconBox.layer.shadowOpacity = 0.20f;
        _iconBox.layer.shadowRadius = 4.0f;
        _iconBox.layer.shadowOffset = CGSizeMake(0, 2.0f);
        _iconBox.userInteractionEnabled = NO;
        [self addSubview:_iconBox];

        UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:24.0f weight:UIImageSymbolWeightMedium];
        UIImage *img = [UIImage systemImageNamed:sym withConfiguration:cfg];
        UIImageView *iv = [[UIImageView alloc] initWithFrame:CGRectMake(10.0f, 10.0f, 32.0f, 32.0f)];
        iv.contentMode = UIViewContentModeScaleAspectFit;
        iv.image = [img imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
        iv.tintColor = [UIColor whiteColor];
        iv.userInteractionEnabled = NO;
        [_iconBox addSubview:iv];

        UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(2.0f, 64.0f, 106.0f, 18.0f)];
        lbl.font = [UIFont systemFontOfSize:12.0f weight:UIFontWeightMedium];
        lbl.textColor = [MBTheme menuBarTextColor];
        lbl.textAlignment = NSTextAlignmentCenter;
        lbl.text = title;
        lbl.userInteractionEnabled = NO;
        [self addSubview:lbl];
    }
    return self;
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    _iconBox.alpha = highlighted ? 0.72f : 1.0f;
    _iconBox.transform = highlighted ? CGAffineTransformMakeScale(0.95f, 0.95f) : CGAffineTransformIdentity;
}

@end

#pragma mark - MBSystemWindow

@interface MBSystemWindow () <UIGestureRecognizerDelegate>
@property (nonatomic, assign) BOOL isAboutMode;
@property (nonatomic, copy) NSString *currentPane;
@property (nonatomic, weak, nullable) id closeTarget;
@property (nonatomic, nullable) SEL closeAction;

@property (nonatomic, strong) UIVisualEffectView *blurView;
@property (nonatomic, strong) UIView *titleBar;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIButton *backButton;
@property (nonatomic, strong) UISegmentedControl *aboutTabs;
@property (nonatomic, strong) UIScrollView *bodyView;

@property (nonatomic, strong, nullable) UILabel *liveVolValLabel;
@property (nonatomic, strong, nullable) UILabel *liveBrightValLabel;
@property (nonatomic, strong, nullable) UILabel *liveClockLabel;
@property (nonatomic, strong, nullable) NSTimer *clockTimer;
@property (nonatomic, assign) CGPoint dragStartCenter;
@end

@implementation MBSystemWindow

#pragma mark - Hardware & Storage Info

+ (NSString *)_sysctlString:(const char *)name {
    size_t size = 0;
    if (sysctlbyname(name, NULL, &size, NULL, 0) != 0 || size == 0) return @"";
    char *buf = (char *)calloc(1, size + 1);
    if (!buf) return @"";
    NSString *res = @"";
    if (sysctlbyname(name, buf, &size, NULL, 0) == 0) {
        res = [NSString stringWithUTF8String:buf] ?: @"";
    }
    free(buf);
    return res;
}

+ (NSString *)hardwareMachineID {
    NSString *m = [self _sysctlString:"hw.machine"];
    return m.length > 0 ? m : [UIDevice currentDevice].model;
}

+ (NSString *)osBuildString {
    return [self _sysctlString:"kern.osversion"];
}

+ (NSString *)marketingModelName {
    NSString *m = [self hardwareMachineID];
    NSDictionary<NSString *, NSString *> *map = @{
        @"iPad13,16": @"iPad Air (第 5 代)",
        @"iPad13,17": @"iPad Air (第 5 代，蜂窝网络)",
        @"iPad13,1":  @"iPad Air (第 4 代)",
        @"iPad13,2":  @"iPad Air (第 4 代，蜂窝网络)",
        @"iPad13,4":  @"iPad Pro 11 英寸 (第 3 代)",
        @"iPad13,5":  @"iPad Pro 11 英寸 (第 3 代)",
        @"iPad13,6":  @"iPad Pro 11 英寸 (第 3 代)",
        @"iPad13,7":  @"iPad Pro 11 英寸 (第 3 代)",
        @"iPad13,8":  @"iPad Pro 12.9 英寸 (第 5 代)",
        @"iPad13,9":  @"iPad Pro 12.9 英寸 (第 5 代)",
        @"iPad13,10": @"iPad Pro 12.9 英寸 (第 5 代)",
        @"iPad13,11": @"iPad Pro 12.9 英寸 (第 5 代)",
        @"iPad14,1":  @"iPad mini (第 6 代)",
        @"iPad14,2":  @"iPad mini (第 6 代，蜂窝网络)",
        @"iPad12,1":  @"iPad (第 9 代)",
        @"iPad12,2":  @"iPad (第 9 代，蜂窝网络)",
        @"iPad11,3":  @"iPad Air (第 3 代)",
        @"iPad11,4":  @"iPad Air (第 3 代，蜂窝网络)",
        @"iPad8,1":   @"iPad Pro 11 英寸",
        @"iPad8,5":   @"iPad Pro 12.9 英寸 (第 3 代)",
        @"iPad8,9":   @"iPad Pro 11 英寸 (第 2 代)",
        @"iPad8,11":  @"iPad Pro 12.9 英寸 (第 4 代)"
    };
    return map[m] ?: [NSString stringWithFormat:@"iPad (%@)", m];
}

+ (NSString *)chipDisplayName {
    NSString *m = [self hardwareMachineID];
    NSInteger cores = [NSProcessInfo processInfo].processorCount;
    if ([m isEqualToString:@"iPad13,16"] || [m isEqualToString:@"iPad13,17"] ||
        ([m hasPrefix:@"iPad13,"] && m.length >= 8 && [m substringFromIndex:7].integerValue >= 4 && [m substringFromIndex:7].integerValue <= 11)) {
        return [NSString stringWithFormat:@"Apple M1 (%ld 核)", (long)cores];
    }
    if ([m isEqualToString:@"iPad13,1"] || [m isEqualToString:@"iPad13,2"]) return @"Apple A14 Bionic";
    if ([m isEqualToString:@"iPad14,1"] || [m isEqualToString:@"iPad14,2"]) return @"Apple A15 Bionic";
    if ([m hasPrefix:@"iPad14,"]) return [NSString stringWithFormat:@"Apple M2 (%ld 核)", (long)cores];
    if ([m hasPrefix:@"iPad12,"]) return @"Apple A13 Bionic";
    if ([m hasPrefix:@"iPad11,"]) return @"Apple A12 Bionic";
    if ([m hasPrefix:@"iPad8,9"] || [m hasPrefix:@"iPad8,10"] || [m hasPrefix:@"iPad8,11"] || [m hasPrefix:@"iPad8,12"]) return @"Apple A12Z Bionic";
    if ([m hasPrefix:@"iPad8,"]) return @"Apple A12X Bionic";
    return [NSString stringWithFormat:@"Apple Silicon (%ld 核)", (long)cores];
}

+ (NSInteger)roundedMemoryGB {
    double gb = (double)[NSProcessInfo processInfo].physicalMemory / (1024.0 * 1024.0 * 1024.0);
    // Snap to standard Apple RAM capacities (iOS reports ~7.45 GB on 8 GB devices)
    NSArray<NSNumber *> *std = @[@2, @3, @4, @6, @8, @12, @16];
    for (NSNumber *n in std) {
        if (gb <= n.doubleValue + 0.35) return n.integerValue;
    }
    return (NSInteger)llround(gb);
}

+ (void)getStorageTotalGB:(double *)outTotalGB freeGB:(double *)outFreeGB {
    double total = 0.0;
    double avail = 0.0;
    NSURL *u = [NSURL fileURLWithPath:@"/var/mobile"];
    NSNumber *totNum = nil;
    NSNumber *impNum = nil;
    NSNumber *stdNum = nil;
    [u getResourceValue:&totNum forKey:NSURLVolumeTotalCapacityKey error:nil];
    [u getResourceValue:&impNum forKey:NSURLVolumeAvailableCapacityForImportantUsageKey error:nil];
    [u getResourceValue:&stdNum forKey:NSURLVolumeAvailableCapacityKey error:nil];

    if (totNum.unsignedLongLongValue > 0) {
        total = (double)totNum.unsignedLongLongValue / 1e9;
    }
    if (impNum.unsignedLongLongValue > 0) {
        avail = (double)impNum.unsignedLongLongValue / 1e9;
    } else if (stdNum.unsignedLongLongValue > 0) {
        avail = (double)stdNum.unsignedLongLongValue / 1e9;
    }

    if (total <= 0.1 || avail <= 0.01) {
        struct statfs st;
        if (statfs("/var/mobile", &st) == 0 && st.f_blocks > 0) {
            double bs = (double)st.f_bsize;
            if (total <= 0.1) total = ((double)st.f_blocks * bs) / 1e9;
            if (avail <= 0.01) avail = ((double)st.f_bavail * bs) / 1e9;
        }
    }
    // Snap marketing total capacity (63.9 -> 64, 127.9 -> 128, 255.8 -> 256)
    NSArray<NSNumber *> *caps = @[@32, @64, @128, @256, @512, @1024];
    for (NSNumber *c in caps) {
        if (fabs(total - c.doubleValue) < c.doubleValue * 0.08) {
            total = c.doubleValue;
            break;
        }
    }
    if (outTotalGB) *outTotalGB = total;
    if (outFreeGB) *outFreeGB = MIN(avail, total);
}

#pragma mark - Constructors

+ (instancetype)aboutWindowWithCloseTarget:(id)target action:(SEL)action {
    return [[self alloc] initAsAbout:YES initialPane:nil closeTarget:target action:action];
}

+ (instancetype)preferencesWindowWithInitialPane:(NSString *)pane closeTarget:(id)target action:(SEL)action {
    return [[self alloc] initAsAbout:NO initialPane:(pane.length > 0 ? pane : @"home") closeTarget:target action:action];
}

- (instancetype)initAsAbout:(BOOL)isAbout initialPane:(NSString *)pane closeTarget:(id)target action:(SEL)action {
    CGSize screenSz = [UIScreen mainScreen].bounds.size;
    CGFloat w = isAbout ? MIN(564.0f, screenSz.width - 32.0f) : MIN(584.0f, screenSz.width - 32.0f);
    CGFloat h = isAbout ? 344.0f : 396.0f;
    if ((self = [super initWithFrame:CGRectMake(0, 0, w, h)])) {
        _isAboutMode = isAbout;
        _currentPane = [pane copy] ?: @"home";
        _closeTarget = target;
        _closeAction = action;
        self.backgroundColor = [UIColor clearColor];

        BOOL dark = [MBTheme isDark];
        self.layer.shadowColor = [UIColor blackColor].CGColor;
        self.layer.shadowOpacity = dark ? 0.55f : 0.28f;
        self.layer.shadowRadius = 28.0f;
        self.layer.shadowOffset = CGSizeMake(0, 14.0f);

        UIBlurEffect *blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterial];
        _blurView = [[UIVisualEffectView alloc] initWithEffect:blur];
        _blurView.frame = self.bounds;
        _blurView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        _blurView.layer.cornerRadius = 12.0f;
        _blurView.layer.cornerCurve = kCACornerCurveContinuous;
        _blurView.layer.masksToBounds = YES;
        _blurView.layer.borderWidth = 0.5f;
        _blurView.layer.borderColor = dark
            ? [[UIColor whiteColor] colorWithAlphaComponent:0.18f].CGColor
            : [[UIColor blackColor] colorWithAlphaComponent:0.14f].CGColor;
        [self addSubview:_blurView];

        CGFloat tbH = 44.0f;
        _titleBar = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, tbH)];
        _titleBar.backgroundColor = dark
            ? [[UIColor whiteColor] colorWithAlphaComponent:0.05f]
            : [[UIColor whiteColor] colorWithAlphaComponent:0.42f];
        [_blurView.contentView addSubview:_titleBar];

        UIPanGestureRecognizer *dragPan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(_handleTitleBarPan:)];
        dragPan.delegate = self;
        dragPan.cancelsTouchesInView = YES;
        [_titleBar addGestureRecognizer:dragPan];

        UIView *tbSep = [[UIView alloc] initWithFrame:CGRectMake(0, tbH - 0.5f, w, 0.5f)];
        tbSep.backgroundColor = dark
            ? [[UIColor whiteColor] colorWithAlphaComponent:0.10f]
            : [[UIColor blackColor] colorWithAlphaComponent:0.10f];
        [_titleBar addSubview:tbSep];

        // macOS Big Sur Traffic Lights (Red closes window)
        UIButton *redDot = [UIButton buttonWithType:UIButtonTypeCustom];
        redDot.frame = CGRectMake(14.0f, 16.0f, 12.0f, 12.0f);
        redDot.backgroundColor = [UIColor colorWithRed:1.0f green:0.373f blue:0.337f alpha:1.0f];
        redDot.layer.cornerRadius = 6.0f;
        [redDot addTarget:self action:@selector(_closeTapped) forControlEvents:UIControlEventTouchUpInside];
        [_titleBar addSubview:redDot];

        UIView *yellowDot = [[UIView alloc] initWithFrame:CGRectMake(34.0f, 16.0f, 12.0f, 12.0f)];
        yellowDot.backgroundColor = [UIColor colorWithRed:1.0f green:0.741f blue:0.180f alpha:1.0f];
        yellowDot.layer.cornerRadius = 6.0f;
        [_titleBar addSubview:yellowDot];

        UIView *greenDot = [[UIView alloc] initWithFrame:CGRectMake(54.0f, 16.0f, 12.0f, 12.0f)];
        greenDot.backgroundColor = [UIColor colorWithRed:0.153f green:0.788f blue:0.247f alpha:1.0f];
        greenDot.layer.cornerRadius = 6.0f;
        [_titleBar addSubview:greenDot];

        if (isAbout) {
            _aboutTabs = [[UISegmentedControl alloc] initWithItems:@[@"概览", @"显示器", @"存储空间", @"网络"]];
            _aboutTabs.selectedSegmentIndex = 0;
            _aboutTabs.frame = CGRectMake((w - 280.0f) * 0.5f, 9.0f, 280.0f, 26.0f);
            [_aboutTabs addTarget:self action:@selector(_aboutTabChanged:) forControlEvents:UIControlEventValueChanged];
            [_titleBar addSubview:_aboutTabs];
        } else {
            _backButton = [UIButton buttonWithType:UIButtonTypeSystem];
            _backButton.frame = CGRectMake(76.0f, 8.0f, 64.0f, 28.0f);
            UIImageSymbolConfiguration *bc = [UIImageSymbolConfiguration configurationWithPointSize:13.0f weight:UIImageSymbolWeightSemibold];
            [_backButton setImage:[UIImage systemImageNamed:@"square.grid.3x3.fill" withConfiguration:bc] forState:UIControlStateNormal];
            [_backButton setTitle:@" 全部" forState:UIControlStateNormal];
            _backButton.titleLabel.font = [UIFont systemFontOfSize:12.5f weight:UIFontWeightMedium];
            _backButton.tintColor = [MBTheme menuBarTextColor];
            [_backButton addTarget:self action:@selector(_backToPrefsGrid) forControlEvents:UIControlEventTouchUpInside];
            [_titleBar addSubview:_backButton];

            _titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(144.0f, 0, w - 288.0f, tbH)];
            _titleLabel.font = [UIFont systemFontOfSize:14.0f weight:UIFontWeightSemibold];
            _titleLabel.textColor = [MBTheme menuBarTextColor];
            _titleLabel.textAlignment = NSTextAlignmentCenter;
            [_titleBar addSubview:_titleLabel];
        }

        _bodyView = [[UIScrollView alloc] initWithFrame:CGRectMake(0, tbH, w, h - tbH)];
        _bodyView.backgroundColor = [UIColor clearColor];
        _bodyView.alwaysBounceVertical = NO;
        [_blurView.contentView addSubview:_bodyView];

        if (isAbout) {
            [self _renderAboutTab:0];
        } else {
            [self _renderPrefsPane:_currentPane];
        }
    }
    return self;
}

- (void)dealloc {
    [_clockTimer invalidate];
}

#pragma mark - macOS Window Titlebar Dragging

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldReceiveTouch:(UITouch *)touch {
    UIView *v = touch.view;
    while (v && v != _titleBar) {
        if ([v isKindOfClass:[UIControl class]]) {
            return NO;
        }
        v = v.superview;
    }
    return YES;
}

- (void)_handleTitleBarPan:(UIPanGestureRecognizer *)pan {
    UIView *sup = self.superview;
    if (!sup) return;
    if (pan.state == UIGestureRecognizerStateBegan) {
        _dragStartCenter = self.center;
    } else if (pan.state == UIGestureRecognizerStateChanged || pan.state == UIGestureRecognizerStateEnded) {
        CGPoint tr = [pan translationInView:sup];
        CGFloat halfW = self.bounds.size.width * 0.5f;
        CGFloat halfH = self.bounds.size.height * 0.5f;
        CGFloat supW = sup.bounds.size.width;
        CGFloat supH = sup.bounds.size.height;

        CGFloat barOffset = [[MBMenuBarController sharedController] isBelowStatusBar] ? 24.0f : 0.0f;
        CGFloat minTop = MBMenuBarHeight() + barOffset + 2.0f;
        CGFloat maxTop = MAX(minTop, supH - 44.0f);

        CGFloat nx = _dragStartCenter.x + tr.x;
        CGFloat ny = _dragStartCenter.y + tr.y;

        CGFloat minCenterX = 80.0f - halfW;
        CGFloat maxCenterX = supW - 80.0f + halfW;
        if (nx < minCenterX) nx = minCenterX;
        if (nx > maxCenterX) nx = maxCenterX;

        CGFloat minCenterY = minTop + halfH;
        CGFloat maxCenterY = maxTop + halfH;
        if (ny < minCenterY) ny = minCenterY;
        if (ny > maxCenterY) ny = maxCenterY;

        self.center = CGPointMake(nx, ny);
    }
}

- (void)_clearBody {
    [_clockTimer invalidate];
    _clockTimer = nil;
    _liveClockLabel = nil;
    _liveVolValLabel = nil;
    _liveBrightValLabel = nil;
    for (UIView *v in [_bodyView.subviews copy]) {
        [v removeFromSuperview];
    }
    _bodyView.contentOffset = CGPointZero;
}

- (UIButton *)_makeMacButton:(NSString *)title primary:(BOOL)primary target:(id)target action:(SEL)action {
    BOOL dark = [MBTheme isDark];
    UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
    [b setTitle:title forState:UIControlStateNormal];
    b.titleLabel.font = [UIFont systemFontOfSize:12.5f weight:UIFontWeightMedium];
    b.layer.cornerRadius = 6.0f;
    b.layer.cornerCurve = kCACornerCurveContinuous;
    if (primary) {
        b.backgroundColor = MBBigSurAccentBlue();
        [b setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    } else {
        b.backgroundColor = dark
            ? [[UIColor whiteColor] colorWithAlphaComponent:0.14f]
            : [UIColor colorWithWhite:1.0f alpha:0.86f];
        b.layer.borderWidth = 0.5f;
        b.layer.borderColor = dark
            ? [[UIColor whiteColor] colorWithAlphaComponent:0.16f].CGColor
            : [[UIColor blackColor] colorWithAlphaComponent:0.16f].CGColor;
        [b setTitleColor:[MBTheme menuBarTextColor] forState:UIControlStateNormal];
    }
    [b addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];
    return b;
}

- (void)_addSpecRowAtY:(CGFloat)y labelX:(CGFloat)lx labelW:(CGFloat)lw valW:(CGFloat)vw label:(NSString *)k value:(NSString *)v {
    UILabel *kl = [[UILabel alloc] initWithFrame:CGRectMake(lx, y, lw, 18.0f)];
    kl.font = [UIFont systemFontOfSize:12.0f weight:UIFontWeightSemibold];
    kl.textColor = [MBTheme menuBarTextColor];
    kl.textAlignment = NSTextAlignmentRight;
    kl.text = k;
    [_bodyView addSubview:kl];

    UILabel *vl = [[UILabel alloc] initWithFrame:CGRectMake(lx + lw + 10.0f, y, vw, 18.0f)];
    vl.font = [UIFont systemFontOfSize:12.0f weight:UIFontWeightRegular];
    vl.textColor = [MBTheme menuBarTextColor];
    vl.textAlignment = NSTextAlignmentLeft;
    vl.text = v;
    vl.lineBreakMode = NSLineBreakByTruncatingTail;
    [_bodyView addSubview:vl];
}

#pragma mark - About This Mac Tabs

- (void)_aboutTabChanged:(UISegmentedControl *)seg {
    [self _renderAboutTab:seg.selectedSegmentIndex];
}

- (void)_renderAboutTab:(NSInteger)idx {
    [self _clearBody];
    CGFloat w = _bodyView.bounds.size.width;
    CGFloat h = _bodyView.bounds.size.height;

    if (idx == 0) {
        // Authentic macOS Big Sur "概览" (Overview)
        MBBigSurEmblemView *emblem = [[MBBigSurEmblemView alloc] initWithFrame:CGRectMake(34.0f, 52.0f, 134.0f, 134.0f)];
        emblem.backgroundColor = [UIColor clearColor];
        [_bodyView addSubview:emblem];

        CGFloat rx = 196.0f;
        UIDevice *dev = [UIDevice currentDevice];
        NSMutableAttributedString *hero = [[NSMutableAttributedString alloc] init];
        [hero appendAttributedString:[[NSAttributedString alloc] initWithString:@"iPadOS "
                                                                     attributes:@{NSFontAttributeName: [UIFont systemFontOfSize:26.0f weight:UIFontWeightBold],
                                                                                  NSForegroundColorAttributeName: [MBTheme menuBarTextColor]}]];
        [hero appendAttributedString:[[NSAttributedString alloc] initWithString:dev.systemVersion ?: @"15"
                                                                     attributes:@{NSFontAttributeName: [UIFont systemFontOfSize:26.0f weight:UIFontWeightUltraLight],
                                                                                  NSForegroundColorAttributeName: [MBTheme menuBarTextColor]}]];
        UILabel *heroLbl = [[UILabel alloc] initWithFrame:CGRectMake(rx, 24.0f, w - rx - 20.0f, 32.0f)];
        heroLbl.attributedText = hero;
        [_bodyView addSubview:heroLbl];

        NSString *build = [MBSystemWindow osBuildString];
        UILabel *verLbl = [[UILabel alloc] initWithFrame:CGRectMake(rx, 55.0f, w - rx - 20.0f, 16.0f)];
        verLbl.font = [UIFont systemFontOfSize:11.5f weight:UIFontWeightRegular];
        verLbl.textColor = [MBTheme menuBarSecondaryTextColor];
        verLbl.text = build.length > 0
            ? [NSString stringWithFormat:@"版本 %@ (%@)", dev.systemVersion, build]
            : [NSString stringWithFormat:@"版本 %@", dev.systemVersion];
        [_bodyView addSubview:verLbl];

        UILabel *modelHead = [[UILabel alloc] initWithFrame:CGRectMake(rx, 84.0f, w - rx - 20.0f, 18.0f)];
        modelHead.font = [UIFont systemFontOfSize:13.0f weight:UIFontWeightSemibold];
        modelHead.textColor = [MBTheme menuBarTextColor];
        modelHead.text = [MBSystemWindow marketingModelName];
        [_bodyView addSubview:modelHead];

        CGFloat y = 110.0f;
        CGFloat lw = 64.0f;
        CGFloat vw = w - rx - lw - 24.0f;
        [self _addSpecRowAtY:y labelX:rx labelW:lw valW:vw label:@"芯片" value:[MBSystemWindow chipDisplayName]];
        y += 22.0f;
        [self _addSpecRowAtY:y labelX:rx labelW:lw valW:vw label:@"内存" value:[NSString stringWithFormat:@"%ld GB", (long)[MBSystemWindow roundedMemoryGB]]];
        y += 22.0f;
        [self _addSpecRowAtY:y labelX:rx labelW:lw valW:vw label:@"启动磁盘" value:@"Macintosh HD (APFS)"];
        y += 22.0f;
        [self _addSpecRowAtY:y labelX:rx labelW:lw valW:vw label:@"机型标识" value:[MBSystemWindow hardwareMachineID]];
        y += 22.0f;
        NSTimeInterval up = [NSProcessInfo processInfo].systemUptime;
        [self _addSpecRowAtY:y labelX:rx labelW:lw valW:vw label:@"运行时间"
                       value:[NSString stringWithFormat:@"%d 小时 %d 分钟", (int)(up / 3600), ((int)up % 3600) / 60]];

        UIButton *prefBtn = [self _makeMacButton:@"系统偏好设置…" primary:NO target:self action:@selector(_jumpToPrefsFromAbout)];
        prefBtn.frame = CGRectMake(rx, 240.0f, 118.0f, 26.0f);
        [_bodyView addSubview:prefBtn];

        UIButton *netBtn = [self _makeMacButton:@"网络详情…" primary:NO target:self action:@selector(_jumpToNetTab)];
        netBtn.frame = CGRectMake(rx + 128.0f, 240.0f, 96.0f, 26.0f);
        [_bodyView addSubview:netBtn];

        _bodyView.contentSize = CGSizeMake(w, h);
    } else if (idx == 1) {
        [self _renderDisplayPaneIntoBody:NO];
    } else if (idx == 2) {
        [self _renderStorageTab];
    } else if (idx == 3) {
        [self _renderNetworkPaneIntoBody:NO];
    }
}

- (void)_jumpToPrefsFromAbout {
    [[MBMenuBarController sharedController] showSystemPreferencesPane:@"home"];
}

- (void)_jumpToNetTab {
    _aboutTabs.selectedSegmentIndex = 3;
    [self _renderAboutTab:3];
}

- (void)_renderStorageTab {
    CGFloat w = _bodyView.bounds.size.width;
    double totalGB = 64.0, freeGB = 0.0;
    [MBSystemWindow getStorageTotalGB:&totalGB freeGB:&freeGB];
    double usedGB = MAX(0.0, totalGB - freeGB);
    CGFloat usedFrac = (totalGB > 0.1) ? (CGFloat)MIN(1.0, MAX(0.02, usedGB / totalGB)) : 0.5f;

    UIImageSymbolConfiguration *ic = [UIImageSymbolConfiguration configurationWithPointSize:36.0f weight:UIImageSymbolWeightRegular];
    UIImageView *diskIv = [[UIImageView alloc] initWithFrame:CGRectMake(32.0f, 30.0f, 52.0f, 52.0f)];
    diskIv.contentMode = UIViewContentModeScaleAspectFit;
    diskIv.image = [[UIImage systemImageNamed:@"internaldrive.fill" withConfiguration:ic] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    diskIv.tintColor = [UIColor systemGrayColor];
    [_bodyView addSubview:diskIv];

    UILabel *diskName = [[UILabel alloc] initWithFrame:CGRectMake(98.0f, 32.0f, 180.0f, 22.0f)];
    diskName.font = [UIFont systemFontOfSize:15.0f weight:UIFontWeightSemibold];
    diskName.textColor = [MBTheme menuBarTextColor];
    diskName.text = @"Macintosh HD";
    [_bodyView addSubview:diskName];

    UILabel *capLbl = [[UILabel alloc] initWithFrame:CGRectMake(98.0f, 54.0f, w - 130.0f, 18.0f)];
    capLbl.font = [UIFont systemFontOfSize:12.5f weight:UIFontWeightRegular];
    capLbl.textColor = [MBTheme menuBarSecondaryTextColor];
    capLbl.text = [NSString stringWithFormat:@"%.1f GB 可用（共 %.0f GB · 闪存 APFS）", freeGB, totalGB];
    [_bodyView addSubview:capLbl];

    // Authentic macOS multi-segment colored storage bar
    CGFloat barX = 32.0f, barY = 110.0f, barW = w - 64.0f, barH = 26.0f;
    UIView *barBg = [[UIView alloc] initWithFrame:CGRectMake(barX, barY, barW, barH)];
    barBg.backgroundColor = [MBTheme isDark]
        ? [[UIColor whiteColor] colorWithAlphaComponent:0.12f]
        : [[UIColor blackColor] colorWithAlphaComponent:0.08f];
    barBg.layer.cornerRadius = 6.0f;
    barBg.layer.masksToBounds = YES;
    [_bodyView addSubview:barBg];

    CGFloat totalUsedW = barW * usedFrac;
    CGFloat sysW = MIN(totalUsedW, totalUsedW * 0.28f);
    CGFloat appW = MAX(0.0f, totalUsedW - sysW);

    UIView *sysSeg = [[UIView alloc] initWithFrame:CGRectMake(0, 0, sysW, barH)];
    sysSeg.backgroundColor = [UIColor systemIndigoColor];
    [barBg addSubview:sysSeg];

    UIView *appSeg = [[UIView alloc] initWithFrame:CGRectMake(sysW + 1.0f, 0, MAX(0.0f, appW - 1.0f), barH)];
    appSeg.backgroundColor = MBBigSurAccentBlue();
    [barBg addSubview:appSeg];

    // Legend dots
    NSArray *legends = @[
        @{@"c": [UIColor systemIndigoColor], @"t": [NSString stringWithFormat:@"系统与框架 (约 %.1f GB)", usedGB * 0.28]},
        @{@"c": MBBigSurAccentBlue(),        @"t": [NSString stringWithFormat:@"应用与个人数据 (约 %.1f GB)", usedGB * 0.72]},
        @{@"c": [UIColor systemGray3Color],  @"t": [NSString stringWithFormat:@"可用空间 (%.1f GB)", freeGB]}
    ];
    CGFloat ly = 156.0f;
    for (NSDictionary *lg in legends) {
        UIView *dot = [[UIView alloc] initWithFrame:CGRectMake(34.0f, ly + 4.0f, 10.0f, 10.0f)];
        dot.backgroundColor = lg[@"c"];
        dot.layer.cornerRadius = 3.0f;
        [_bodyView addSubview:dot];

        UILabel *tl = [[UILabel alloc] initWithFrame:CGRectMake(52.0f, ly, w - 84.0f, 18.0f)];
        tl.font = [UIFont systemFontOfSize:12.5f weight:UIFontWeightRegular];
        tl.textColor = [MBTheme menuBarTextColor];
        tl.text = lg[@"t"];
        [_bodyView addSubview:tl];
        ly += 26.0f;
    }

    UIButton *openBtn = [self _makeMacButton:@"在 iPadOS 设置中管理储存…" primary:NO target:self action:@selector(_openIOSStorage)];
    openBtn.frame = CGRectMake(w - 208.0f, 248.0f, 176.0f, 26.0f);
    [_bodyView addSubview:openBtn];

    _bodyView.contentSize = CGSizeMake(w, 290.0f);
}

#pragma mark - System Preferences Panes

- (void)_backToPrefsGrid {
    [self _renderPrefsPane:@"home"];
}

- (void)_prefTileTapped:(MBPrefTileButton *)btn {
    if ([btn.paneKey isEqualToString:@"about"]) {
        [[MBMenuBarController sharedController] showAboutThisDevice];
        return;
    }
    [self _renderPrefsPane:btn.paneKey];
}

- (void)_renderPrefsPane:(NSString *)pane {
    _currentPane = [pane copy] ?: @"home";
    [self _clearBody];
    BOOL isHome = [_currentPane isEqualToString:@"home"];
    _backButton.hidden = isHome;

    NSDictionary *titles = @{
        @"home": @"系统偏好设置",
        @"general": @"通用",
        @"network": @"网络",
        @"bluetooth": @"蓝牙",
        @"sound": @"声音",
        @"display": @"显示器",
        @"battery": @"电池",
        @"datetime": @"日期与时间"
    };
    _titleLabel.text = titles[_currentPane] ?: @"系统偏好设置";

    if (isHome) {
        [self _renderPrefsGrid];
    } else if ([_currentPane isEqualToString:@"general"]) {
        [self _renderGeneralPane];
    } else if ([_currentPane isEqualToString:@"network"]) {
        [self _renderNetworkPaneIntoBody:YES];
    } else if ([_currentPane isEqualToString:@"bluetooth"]) {
        [self _renderBluetoothPane];
    } else if ([_currentPane isEqualToString:@"sound"]) {
        [self _renderSoundPane];
    } else if ([_currentPane isEqualToString:@"display"]) {
        [self _renderDisplayPaneIntoBody:YES];
    } else if ([_currentPane isEqualToString:@"battery"]) {
        [self _renderBatteryPane];
    } else if ([_currentPane isEqualToString:@"datetime"]) {
        [self _renderDateTimePane];
    }
}

- (void)_renderPrefsGrid {
    CGFloat w = _bodyView.bounds.size.width;
    NSArray *items = @[
        @{@"t": @"通用",       @"i": @"gearshape.fill",     @"c": [UIColor systemGrayColor],   @"k": @"general"},
        @{@"t": @"网络",       @"i": @"network",            @"c": MBBigSurAccentBlue(),        @"k": @"network"},
        @{@"t": @"蓝牙",       @"i": @"wave.3.right",       @"c": [UIColor systemIndigoColor], @"k": @"bluetooth"},
        @{@"t": @"声音",       @"i": @"speaker.wave.3.fill",@"c": [UIColor systemPinkColor],   @"k": @"sound"},
        @{@"t": @"显示器",     @"i": @"sun.max.fill",       @"c": [UIColor systemTealColor],   @"k": @"display"},
        @{@"t": @"电池",       @"i": @"battery.100",        @"c": [UIColor systemGreenColor],  @"k": @"battery"},
        @{@"t": @"日期与时间", @"i": @"clock.fill",         @"c": [UIColor systemRedColor],    @"k": @"datetime"},
        @{@"t": @"关于本机",   @"i": @"info.circle.fill",   @"c": [UIColor systemPurpleColor], @"k": @"about"}
    ];

    NSInteger cols = 4;
    CGFloat tileW = 110.0f, tileH = 92.0f;
    CGFloat gapX = MAX(10.0f, (w - cols * tileW) / (cols + 1));
    CGFloat startY = 34.0f;

    for (NSInteger idx = 0; idx < (NSInteger)items.count; idx++) {
        NSDictionary *it = items[idx];
        NSInteger r = idx / cols;
        NSInteger c = idx % cols;
        MBPrefTileButton *tile = [[MBPrefTileButton alloc] initWithTitle:it[@"t"] icon:it[@"i"] color:it[@"c"] paneKey:it[@"k"]];
        tile.frame = CGRectMake(gapX + c * (tileW + gapX), startY + r * (tileH + 20.0f), tileW, tileH);
        [tile addTarget:self action:@selector(_prefTileTapped:) forControlEvents:UIControlEventTouchUpInside];
        [_bodyView addSubview:tile];
    }

    UIButton *iosBtn = [self _makeMacButton:@"打开 iPadOS 系统设置…" primary:NO target:self action:@selector(_openIOSSettings)];
    iosBtn.frame = CGRectMake(w - 196.0f, 296.0f, 168.0f, 28.0f);
    [_bodyView addSubview:iosBtn];

    _bodyView.contentSize = CGSizeMake(w, 340.0f);
}

- (UIView *)_makeCardAtY:(CGFloat)y height:(CGFloat)h {
    BOOL dark = [MBTheme isDark];
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(24.0f, y, _bodyView.bounds.size.width - 48.0f, h)];
    card.backgroundColor = dark
        ? [[UIColor whiteColor] colorWithAlphaComponent:0.06f]
        : [[UIColor whiteColor] colorWithAlphaComponent:0.55f];
    card.layer.cornerRadius = 10.0f;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.layer.borderWidth = 0.5f;
    card.layer.borderColor = dark
        ? [[UIColor whiteColor] colorWithAlphaComponent:0.10f].CGColor
        : [[UIColor blackColor] colorWithAlphaComponent:0.08f].CGColor;
    [_bodyView addSubview:card];
    return card;
}

- (void)_addSwitchRowInCard:(UIView *)card y:(CGFloat)y title:(NSString *)title on:(BOOL)on action:(SEL)action {
    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(16.0f, y, card.bounds.size.width - 96.0f, 36.0f)];
    lbl.font = [UIFont systemFontOfSize:13.5f weight:UIFontWeightRegular];
    lbl.textColor = [MBTheme menuBarTextColor];
    lbl.text = title;
    [card addSubview:lbl];

    UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectZero];
    sw.on = on;
    sw.onTintColor = MBBigSurAccentBlue();
    sw.transform = CGAffineTransformMakeScale(0.76f, 0.76f);
    sw.center = CGPointMake(card.bounds.size.width - 36.0f, y + 18.0f);
    [sw addTarget:self action:action forControlEvents:UIControlEventValueChanged];
    [card addSubview:sw];
}

- (void)_renderGeneralPane {
    MBMenuBarController *ctrl = [MBMenuBarController sharedController];
    UIView *card = [self _makeCardAtY:16.0f height:244.0f];
    [self _addSwitchRowInCard:card y:8.0f   title:@"深色外观" on:MBIsDarkModeEnabled() action:@selector(_swDarkMode:)];
    [self _addSwitchRowInCard:card y:54.0f  title:@"软件窗口下移避让菜单栏（macOS 布局）" on:ctrl.isAppShiftBelowBarEnabled action:@selector(_swAppShift:)];
    [self _addSwitchRowInCard:card y:100.0f title:@"在 App 内自动隐藏菜单栏（顶部下滑唤出）" on:ctrl.isAutoHideInAppsEnabled action:@selector(_swAutoHide:)];
    [self _addSwitchRowInCard:card y:146.0f title:@"禁止顶部系统下拉（通知中心/控制中心）" on:ctrl.isBlockTopPullDownEnabled action:@selector(_swBlockPullDown:)];
    [self _addSwitchRowInCard:card y:192.0f title:@"菜单栏显示在状态栏下方" on:ctrl.isBelowStatusBar action:@selector(_swBarPos:)];

    UIButton *iosBtn = [self _makeMacButton:@"打开 iPadOS 通用设置…" primary:NO target:self action:@selector(_openIOSSettings)];
    iosBtn.frame = CGRectMake(_bodyView.bounds.size.width - 196.0f, 296.0f, 172.0f, 28.0f);
    [_bodyView addSubview:iosBtn];
    _bodyView.contentSize = CGSizeMake(_bodyView.bounds.size.width, 340.0f);
}

- (void)_renderNetworkPaneIntoBody:(BOOL)showIOSButton {
    CGFloat w = _bodyView.bounds.size.width;
    BOOL wifiOn = YES;
    NSString *ssid = nil;
    @try {
        Class wc = MBClassNamed(@"SBWiFiManager");
        if (wc && [wc respondsToSelector:@selector(sharedInstance)]) {
            id mgr = [wc sharedInstance];
            if ([mgr respondsToSelector:@selector(wiFiEnabled)]) wifiOn = [mgr wiFiEnabled];
            if ([mgr respondsToSelector:@selector(currentNetworkName)]) ssid = [mgr currentNetworkName];
        }
    } @catch (NSException *ex) {}

    NSString *ip = MBPrimaryIPv4Address();
    NSString *vpnIf = nil, *vpnIP = nil;
    BOOL vpnOn = MBIsVPNConnected(&vpnIf, &vpnIP);

    UIView *wifiCard = [self _makeCardAtY:18.0f height:112.0f];
    [self _addSwitchRowInCard:wifiCard y:6.0f title:[NSString stringWithFormat:@"Wi-Fi  (%@)", (wifiOn ? (ssid.length > 0 ? ssid : @"已打开") : @"关闭")]
                           on:wifiOn action:@selector(_swWifi:)];
    UILabel *ipLbl = [[UILabel alloc] initWithFrame:CGRectMake(16.0f, 48.0f, wifiCard.bounds.size.width - 32.0f, 20.0f)];
    ipLbl.font = [UIFont systemFontOfSize:12.5f];
    ipLbl.textColor = [MBTheme menuBarSecondaryTextColor];
    ipLbl.text = [NSString stringWithFormat:@"IPv4 地址：%@   ·   接口：en0", ip];
    [wifiCard addSubview:ipLbl];

    [self _addSwitchRowInCard:wifiCard y:70.0f title:@"飞行模式" on:MBIsAirplaneModeEnabled() action:@selector(_swAirplane:)];

    UIView *vpnCard = [self _makeCardAtY:144.0f height:76.0f];
    UIView *dot = [[UIView alloc] initWithFrame:CGRectMake(16.0f, 22.0f, 10.0f, 10.0f)];
    dot.backgroundColor = vpnOn ? [UIColor systemGreenColor] : [UIColor systemGrayColor];
    dot.layer.cornerRadius = 5.0f;
    [vpnCard addSubview:dot];

    UILabel *vTitle = [[UILabel alloc] initWithFrame:CGRectMake(34.0f, 16.0f, vpnCard.bounds.size.width - 50.0f, 20.0f)];
    vTitle.font = [UIFont systemFontOfSize:13.5f weight:UIFontWeightSemibold];
    vTitle.textColor = [MBTheme menuBarTextColor];
    vTitle.text = vpnOn ? @"VPN：已连接" : @"VPN：未连接";
    [vpnCard addSubview:vTitle];

    UILabel *vSub = [[UILabel alloc] initWithFrame:CGRectMake(34.0f, 40.0f, vpnCard.bounds.size.width - 50.0f, 18.0f)];
    vSub.font = [UIFont systemFontOfSize:12.0f];
    vSub.textColor = [MBTheme menuBarSecondaryTextColor];
    vSub.text = vpnOn
        ? [NSString stringWithFormat:@"隧道接口：%@   ·   隧道 IP：%@", vpnIf ?: @"utun", vpnIP ?: @"--"]
        : @"当前未检测到活跃 VPN 隧道";
    [vpnCard addSubview:vSub];

    if (showIOSButton) {
        UIButton *iosBtn = [self _makeMacButton:@"打开 iPadOS Wi-Fi 设置…" primary:NO target:self action:@selector(_openIOSWifi)];
        iosBtn.frame = CGRectMake(w - 200.0f, 296.0f, 176.0f, 28.0f);
        [_bodyView addSubview:iosBtn];
    }
    _bodyView.contentSize = CGSizeMake(w, 336.0f);
}

- (void)_renderBluetoothPane {
    CGFloat w = _bodyView.bounds.size.width;
    dlopen("/System/Library/PrivateFrameworks/BluetoothManager.framework/BluetoothManager", RTLD_LAZY);
    BluetoothManager *mgr = nil;
    BOOL btOn = NO;
    NSArray<BluetoothDevice *> *paired = nil;
    @try {
        Class cls = MBClassNamed(@"BluetoothManager");
        if (cls && [cls respondsToSelector:@selector(sharedInstance)]) {
            mgr = [cls sharedInstance];
            btOn = ([mgr respondsToSelector:@selector(powered)] && [mgr powered]) ||
                   ([mgr respondsToSelector:@selector(enabled)] && [mgr enabled]);
            if (btOn && [mgr respondsToSelector:@selector(pairedDevices)]) {
                paired = [mgr pairedDevices];
            }
        }
    } @catch (NSException *ex) {}

    UIView *hdrCard = [self _makeCardAtY:18.0f height:52.0f];
    [self _addSwitchRowInCard:hdrCard y:8.0f title:(btOn ? @"蓝牙：已开启" : @"蓝牙：关闭") on:btOn action:@selector(_swBT:)];

    CGFloat y = 84.0f;
    if (btOn && paired.count > 0) {
        NSInteger cnt = MIN((NSInteger)paired.count, 5);
        UIView *devCard = [self _makeCardAtY:y height:cnt * 42.0f + 8.0f];
        for (NSInteger i = 0; i < cnt; i++) {
            BluetoothDevice *dev = paired[i];
            NSString *name = [dev respondsToSelector:@selector(name)] ? ([dev name] ?: @"蓝牙设备") : @"蓝牙设备";
            BOOL isConn = [dev respondsToSelector:@selector(connected)] ? [dev connected] : NO;
            CGFloat ry = 4.0f + i * 42.0f;

            UILabel *nl = [[UILabel alloc] initWithFrame:CGRectMake(16.0f, ry, devCard.bounds.size.width - 120.0f, 40.0f)];
            nl.font = [UIFont systemFontOfSize:13.5f weight:UIFontWeightMedium];
            nl.textColor = [MBTheme menuBarTextColor];
            nl.text = name;
            [devCard addSubview:nl];

            UILabel *st = [[UILabel alloc] initWithFrame:CGRectMake(devCard.bounds.size.width - 96.0f, ry, 80.0f, 40.0f)];
            st.font = [UIFont systemFontOfSize:12.0f weight:UIFontWeightMedium];
            st.textColor = isConn ? MBBigSurAccentBlue() : [MBTheme menuBarSecondaryTextColor];
            st.textAlignment = NSTextAlignmentRight;
            st.text = isConn ? @"已连接" : @"未连接";
            [devCard addSubview:st];
        }
        y += cnt * 42.0f + 22.0f;
    } else {
        UILabel *empty = [[UILabel alloc] initWithFrame:CGRectMake(28.0f, y + 10.0f, w - 56.0f, 22.0f)];
        empty.font = [UIFont systemFontOfSize:13.0f];
        empty.textColor = [MBTheme menuBarSecondaryTextColor];
        empty.text = btOn ? @"暂无已配对蓝牙设备" : @"打开蓝牙以查看已配对设备";
        [_bodyView addSubview:empty];
    }

    UIButton *iosBtn = [self _makeMacButton:@"打开 iPadOS 蓝牙设置…" primary:NO target:self action:@selector(_openIOSBT)];
    iosBtn.frame = CGRectMake(w - 196.0f, MAX(296.0f, y + 6.0f), 172.0f, 28.0f);
    [_bodyView addSubview:iosBtn];
    _bodyView.contentSize = CGSizeMake(w, MAX(340.0f, y + 46.0f));
}

- (void)_renderSoundPane {
    CGFloat w = _bodyView.bounds.size.width;
    float vol = 0.5f;
    NSString *outName = @"内置扬声器";
    @try {
        Class cls = MBClassNamed(@"AVSystemController");
        if (cls && [cls respondsToSelector:@selector(sharedAVSystemController)]) {
            id ctrl = [cls sharedAVSystemController];
            if ([ctrl respondsToSelector:@selector(getVolume:forCategory:)]) {
                float v = 0.0f;
                if ([ctrl getVolume:&v forCategory:@"Audio/Video"]) vol = MAX(0.0f, MIN(1.0f, v));
            }
        }
        Class avCls = MBClassNamed(@"AVAudioSession");
        if (avCls && [avCls respondsToSelector:@selector(sharedInstance)]) {
            id sess = [avCls performSelector:@selector(sharedInstance)];
            id route = [sess valueForKey:@"currentRoute"];
            NSArray *outputs = [route valueForKey:@"outputs"];
            NSString *n = [outputs.firstObject valueForKey:@"portName"];
            if (n.length > 0) outName = n;
        }
    } @catch (NSException *ex) {}

    UIView *card = [self _makeCardAtY:20.0f height:136.0f];
    UILabel *valLbl = nil;
    UIView *sl = MBBigSurMakeSliderControl(@"输出音量", @"speaker.fill", @"speaker.wave.3.fill",
                                           vol, 0.0f, 1.0f, self, @selector(_liveVolSlider:), &valLbl, nil);
    sl.frame = CGRectMake(16.0f, 14.0f, card.bounds.size.width - 32.0f, 58.0f);
    _liveVolValLabel = valLbl;
    [card addSubview:sl];

    [self _addSwitchRowInCard:card y:86.0f title:[NSString stringWithFormat:@"静音  (当前输出：%@)", outName]
                           on:(vol <= 0.005f) action:@selector(_swMute:)];

    UIButton *iosBtn = [self _makeMacButton:@"打开 iPadOS 声音设置…" primary:NO target:self action:@selector(_openIOSSound)];
    iosBtn.frame = CGRectMake(w - 196.0f, 296.0f, 172.0f, 28.0f);
    [_bodyView addSubview:iosBtn];
    _bodyView.contentSize = CGSizeMake(w, 340.0f);
}

- (void)_renderDisplayPaneIntoBody:(BOOL)showIOSButton {
    CGFloat w = _bodyView.bounds.size.width;
    UIScreen *scr = [UIScreen mainScreen];
    CGSize nat = scr.nativeBounds.size;
    CGFloat scale = scr.scale;
    float br = MBGetSystemBrightness();
    if (br < 0.0f) br = 0.5f;

    UIView *topCard = [self _makeCardAtY:18.0f height:82.0f];
    UIImageSymbolConfiguration *ic = [UIImageSymbolConfiguration configurationWithPointSize:34.0f weight:UIImageSymbolWeightRegular];
    UIImageView *iv = [[UIImageView alloc] initWithFrame:CGRectMake(18.0f, 16.0f, 50.0f, 50.0f)];
    iv.contentMode = UIViewContentModeScaleAspectFit;
    iv.image = [[UIImage systemImageNamed:@"ipad.landscape" withConfiguration:ic] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    iv.tintColor = MBBigSurAccentBlue();
    [topCard addSubview:iv];

    UILabel *dn = [[UILabel alloc] initWithFrame:CGRectMake(82.0f, 18.0f, topCard.bounds.size.width - 96.0f, 22.0f)];
    dn.font = [UIFont systemFontOfSize:14.5f weight:UIFontWeightSemibold];
    dn.textColor = [MBTheme menuBarTextColor];
    dn.text = @"内置 Liquid Retina 显示屏";
    [topCard addSubview:dn];

    UILabel *res = [[UILabel alloc] initWithFrame:CGRectMake(82.0f, 44.0f, topCard.bounds.size.width - 96.0f, 18.0f)];
    res.font = [UIFont systemFontOfSize:12.5f];
    res.textColor = [MBTheme menuBarSecondaryTextColor];
    res.text = [NSString stringWithFormat:@"原生分辨率：%.0f × %.0f (Retina @%.0fx)", MAX(nat.width, nat.height), MIN(nat.width, nat.height), scale];
    [topCard addSubview:res];

    UIView *ctrlCard = [self _makeCardAtY:112.0f height:164.0f];
    UILabel *valLbl = nil;
    UIView *sl = MBBigSurMakeSliderControl(@"屏幕亮度", @"sun.min.fill", @"sun.max.fill",
                                           (float)br, 0.02f, 1.0f, self, @selector(_liveBrightSlider:), &valLbl, nil);
    sl.frame = CGRectMake(16.0f, 12.0f, ctrlCard.bounds.size.width - 32.0f, 58.0f);
    _liveBrightValLabel = valLbl;
    [ctrlCard addSubview:sl];

    [self _addSwitchRowInCard:ctrlCard y:78.0f title:@"深色外观" on:MBIsDarkModeEnabled() action:@selector(_swDarkMode:)];

    BOOL rotLocked = NO;
    @try {
        Class cls = MBClassNamed(@"SBOrientationLockManager");
        if (cls && [cls respondsToSelector:@selector(sharedInstance)]) {
            id mgr = [cls sharedInstance];
            if ([mgr respondsToSelector:@selector(isUserLocked)]) rotLocked = [mgr isUserLocked];
            else if ([mgr respondsToSelector:@selector(isLocked)]) rotLocked = [mgr isLocked];
        }
    } @catch (NSException *ex) {}
    [self _addSwitchRowInCard:ctrlCard y:120.0f title:@"锁定屏幕旋转" on:rotLocked action:@selector(_swRotLock:)];

    if (showIOSButton) {
        UIButton *iosBtn = [self _makeMacButton:@"打开 iPadOS 显示设置…" primary:NO target:self action:@selector(_openIOSDisplay)];
        iosBtn.frame = CGRectMake(w - 196.0f, 296.0f, 172.0f, 28.0f);
        [_bodyView addSubview:iosBtn];
    }
    _bodyView.contentSize = CGSizeMake(w, 336.0f);
}

- (void)_renderBatteryPane {
    CGFloat w = _bodyView.bounds.size.width;
    UIDevice *d = [UIDevice currentDevice];
    d.batteryMonitoringEnabled = YES;
    int pct = (d.batteryLevel < 0.0f) ? 100 : (int)roundf(d.batteryLevel * 100.0f);
    BOOL plugged = (d.batteryState == UIDeviceBatteryStateCharging || d.batteryState == UIDeviceBatteryStateFull);

    UIView *card = [self _makeCardAtY:20.0f height:196.0f];
    UILabel *bigPct = [[UILabel alloc] initWithFrame:CGRectMake(18.0f, 14.0f, 120.0f, 36.0f)];
    bigPct.font = [UIFont monospacedDigitSystemFontOfSize:28.0f weight:UIFontWeightBold];
    bigPct.textColor = (d.batteryState == UIDeviceBatteryStateCharging) ? [UIColor systemGreenColor] : [MBTheme menuBarTextColor];
    bigPct.text = [NSString stringWithFormat:@"%d%%", pct];
    [card addSubview:bigPct];

    UILabel *stLbl = [[UILabel alloc] initWithFrame:CGRectMake(18.0f, 52.0f, card.bounds.size.width - 36.0f, 18.0f)];
    stLbl.font = [UIFont systemFontOfSize:12.5f];
    stLbl.textColor = [MBTheme menuBarSecondaryTextColor];
    stLbl.text = [NSString stringWithFormat:@"电源来源：%@  ·  状态：%@",
                  (plugged ? @"电源适配器" : @"内置电池"),
                  (d.batteryState == UIDeviceBatteryStateCharging ? @"正在充电" : (d.batteryState == UIDeviceBatteryStateFull ? @"已充满" : @"未在充电"))];
    [card addSubview:stLbl];

    [self _addSwitchRowInCard:card y:92.0f title:@"低电量模式" on:MBIsLowPowerModeEnabled() action:@selector(_swLPM:)];
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    BOOL showPct = ([ud objectForKey:@"MBBatteryShowPct"] != nil) ? [ud boolForKey:@"MBBatteryShowPct"] : YES;
    [self _addSwitchRowInCard:card y:142.0f title:@"在菜单栏中显示电池百分比" on:showPct action:@selector(_swBatteryPct:)];

    UIButton *iosBtn = [self _makeMacButton:@"打开 iPadOS 电池设置…" primary:NO target:self action:@selector(_openIOSBattery)];
    iosBtn.frame = CGRectMake(w - 196.0f, 296.0f, 172.0f, 28.0f);
    [_bodyView addSubview:iosBtn];
    _bodyView.contentSize = CGSizeMake(w, 340.0f);
}

- (void)_renderDateTimePane {
    CGFloat w = _bodyView.bounds.size.width;
    UIView *topCard = [self _makeCardAtY:18.0f height:68.0f];
    _liveClockLabel = [[UILabel alloc] initWithFrame:CGRectMake(18.0f, 10.0f, topCard.bounds.size.width - 36.0f, 48.0f)];
    _liveClockLabel.font = [UIFont monospacedDigitSystemFontOfSize:22.0f weight:UIFontWeightSemibold];
    _liveClockLabel.textColor = [MBTheme menuBarTextColor];
    _liveClockLabel.textAlignment = NSTextAlignmentCenter;
    [topCard addSubview:_liveClockLabel];
    [self _tickClockPane];
    _clockTimer = [NSTimer scheduledTimerWithTimeInterval:1.0 target:self selector:@selector(_tickClockPane) userInfo:nil repeats:YES];

    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    BOOL showDate = ([ud objectForKey:@"MBClockShowDate"] != nil) ? [ud boolForKey:@"MBClockShowDate"] : YES;
    BOOL showWk   = ([ud objectForKey:@"MBClockShowWeekday"] != nil) ? [ud boolForKey:@"MBClockShowWeekday"] : YES;
    BOOL showSec  = [ud boolForKey:@"MBClockShowSeconds"];
    BOOL use24    = ([ud objectForKey:@"MBClock24Hour"] != nil) ? [ud boolForKey:@"MBClock24Hour"] : YES;

    UIView *card = [self _makeCardAtY:98.0f height:186.0f];
    [self _addSwitchRowInCard:card y:8.0f   title:@"在菜单栏显示日期" on:showDate action:@selector(_swClockDate:)];
    [self _addSwitchRowInCard:card y:52.0f  title:@"在菜单栏显示星期" on:showWk   action:@selector(_swClockWk:)];
    [self _addSwitchRowInCard:card y:96.0f  title:@"显示秒数"         on:showSec  action:@selector(_swClockSec:)];
    [self _addSwitchRowInCard:card y:140.0f title:@"使用 24 小时制"   on:use24    action:@selector(_swClock24:)];

    UIButton *iosBtn = [self _makeMacButton:@"打开 iPadOS 日期设置…" primary:NO target:self action:@selector(_openIOSDateTime)];
    iosBtn.frame = CGRectMake(w - 196.0f, 298.0f, 172.0f, 28.0f);
    [_bodyView addSubview:iosBtn];
    _bodyView.contentSize = CGSizeMake(w, 340.0f);
}

- (void)_tickClockPane {
    if (!_liveClockLabel) return;
    NSDateFormatter *df = [[NSDateFormatter alloc] init];
    df.locale = [NSLocale currentLocale];
    df.dateStyle = NSDateFormatterLongStyle;
    df.timeStyle = NSDateFormatterMediumStyle;
    _liveClockLabel.text = [df stringFromDate:[NSDate date]];
}

#pragma mark - Live Control Actions

- (void)_closeTapped {
    [_clockTimer invalidate];
    _clockTimer = nil;
    if (self.closeTarget && self.closeAction && [self.closeTarget respondsToSelector:self.closeAction]) {
        [self.closeTarget performSelector:self.closeAction withObject:nil afterDelay:0.0];
    }
}

- (void)_swDarkMode:(UISwitch *)sw { MBSetDarkModeEnabled(sw.isOn); }
- (void)_swAppShift:(UISwitch *)sw { [[MBMenuBarController sharedController] toggleAppShiftBelowBar]; }
- (void)_swAutoHide:(UISwitch *)sw { [[MBMenuBarController sharedController] toggleAutoHideInApps]; }
- (void)_swBlockPullDown:(UISwitch *)sw { [[MBMenuBarController sharedController] toggleBlockTopPullDown]; }
- (void)_swBarPos:(UISwitch *)sw { [[MBMenuBarController sharedController] toggleBarPosition]; }
- (void)_swAirplane:(UISwitch *)sw { MBSetAirplaneModeEnabled(sw.isOn); }
- (void)_swLPM:(UISwitch *)sw { MBSetLowPowerModeEnabled(sw.isOn); }

- (void)_bgWifi:(NSNumber *)flag {
    @autoreleasepool {
        @try {
            Class wc = MBClassNamed(@"SBWiFiManager");
            if (wc && [wc respondsToSelector:@selector(sharedInstance)]) {
                id mgr = [wc sharedInstance];
                if ([mgr respondsToSelector:@selector(setWiFiEnabled:)]) [mgr setWiFiEnabled:flag.boolValue];
            }
        } @catch (NSException *ex) {}
    }
}
- (void)_swWifi:(UISwitch *)sw {
    [NSThread detachNewThreadSelector:@selector(_bgWifi:) toTarget:self withObject:@(sw.isOn)];
}

- (void)_bgBT:(NSNumber *)flag {
    @autoreleasepool {
        @try {
            dlopen("/System/Library/PrivateFrameworks/BluetoothManager.framework/BluetoothManager", RTLD_LAZY);
            Class cls = MBClassNamed(@"BluetoothManager");
            if (cls && [cls respondsToSelector:@selector(sharedInstance)]) {
                BluetoothManager *mgr = [cls sharedInstance];
                if ([mgr respondsToSelector:@selector(setPowered:)]) [mgr setPowered:flag.boolValue];
                if ([mgr respondsToSelector:@selector(setEnabled:)]) [mgr setEnabled:flag.boolValue];
            }
        } @catch (NSException *ex) {}
    }
}
- (void)_swBT:(UISwitch *)sw {
    [NSThread detachNewThreadSelector:@selector(_bgBT:) toTarget:self withObject:@(sw.isOn)];
}

- (void)_liveVolSlider:(UISlider *)sl {
    float v = MAX(0.0f, MIN(1.0f, sl.value));
    if (_liveVolValLabel) _liveVolValLabel.text = [NSString stringWithFormat:@"%d%%", (int)roundf(v * 100.0f)];
    @try {
        Class cls = MBClassNamed(@"AVSystemController");
        if (cls && [cls respondsToSelector:@selector(sharedAVSystemController)]) {
            id ctrl = [cls sharedAVSystemController];
            if ([ctrl respondsToSelector:@selector(setVolumeTo:forCategory:)]) [ctrl setVolumeTo:v forCategory:@"Audio/Video"];
        }
    } @catch (NSException *ex) {}
}

- (void)_swMute:(UISwitch *)sw {
    float v = sw.isOn ? 0.0f : 0.5f;
    @try {
        Class cls = MBClassNamed(@"AVSystemController");
        if (cls && [cls respondsToSelector:@selector(sharedAVSystemController)]) {
            id ctrl = [cls sharedAVSystemController];
            if ([ctrl respondsToSelector:@selector(setVolumeTo:forCategory:)]) [ctrl setVolumeTo:v forCategory:@"Audio/Video"];
        }
    } @catch (NSException *ex) {}
}

- (void)_liveBrightSlider:(UISlider *)sl {
    float v = MAX(0.02f, MIN(1.0f, sl.value));
    MBSetSystemBrightness(v);
    if (_liveBrightValLabel) _liveBrightValLabel.text = [NSString stringWithFormat:@"%d%%", (int)roundf((float)v * 100.0f)];
}

- (void)_swRotLock:(UISwitch *)sw {
    @try {
        Class cls = MBClassNamed(@"SBOrientationLockManager");
        if (cls && [cls respondsToSelector:@selector(sharedInstance)]) {
            id mgr = [cls sharedInstance];
            if (sw.isOn && [mgr respondsToSelector:@selector(lock)]) [mgr lock];
            else if (!sw.isOn && [mgr respondsToSelector:@selector(unlock)]) [mgr unlock];
        }
    } @catch (NSException *ex) {}
}

- (void)_swBatteryPct:(UISwitch *)sw {
    [[NSUserDefaults standardUserDefaults] setBool:sw.isOn forKey:@"MBBatteryShowPct"];
    [[NSNotificationCenter defaultCenter] postNotificationName:@"MBMenuBarThemeDidChange" object:nil];
}
- (void)_swClockDate:(UISwitch *)sw { [[NSUserDefaults standardUserDefaults] setBool:sw.isOn forKey:@"MBClockShowDate"]; [[NSNotificationCenter defaultCenter] postNotificationName:@"MBClockPrefsDidChange" object:nil]; }
- (void)_swClockWk:(UISwitch *)sw   { [[NSUserDefaults standardUserDefaults] setBool:sw.isOn forKey:@"MBClockShowWeekday"]; [[NSNotificationCenter defaultCenter] postNotificationName:@"MBClockPrefsDidChange" object:nil]; }
- (void)_swClockSec:(UISwitch *)sw  { [[NSUserDefaults standardUserDefaults] setBool:sw.isOn forKey:@"MBClockShowSeconds"]; [[NSNotificationCenter defaultCenter] postNotificationName:@"MBClockPrefsDidChange" object:nil]; }
- (void)_swClock24:(UISwitch *)sw   { [[NSUserDefaults standardUserDefaults] setBool:sw.isOn forKey:@"MBClock24Hour"]; [[NSNotificationCenter defaultCenter] postNotificationName:@"MBClockPrefsDidChange" object:nil]; }

- (void)_openIOSSettings { [self _closeTapped]; MBOpenApplication(@"com.apple.Preferences"); }
- (void)_openIOSStorage  { [self _closeTapped]; MBOpenSystemURL(@"App-prefs:root=General&path=STORAGE_MGMT"); }
- (void)_openIOSWifi     { [self _closeTapped]; MBOpenSystemURL(@"App-prefs:root=WIFI"); }
- (void)_openIOSBT       { [self _closeTapped]; MBOpenSystemURL(@"App-prefs:root=Bluetooth"); }
- (void)_openIOSSound    { [self _closeTapped]; MBOpenSystemURL(@"App-prefs:root=Sounds"); }
- (void)_openIOSDisplay  { [self _closeTapped]; MBOpenSystemURL(@"App-prefs:root=DISPLAY"); }
- (void)_openIOSBattery  { [self _closeTapped]; MBOpenSystemURL(@"App-prefs:root=BATTERY_USAGE"); }
- (void)_openIOSDateTime { [self _closeTapped]; MBOpenSystemURL(@"App-prefs:root=General&path=DATE_AND_TIME"); }

@end
