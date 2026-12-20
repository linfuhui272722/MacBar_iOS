#import "MBCore.h"
#import "MBMenuBarController.h"
#import "DisplaysExtra.h"
#import "MBTheme.h"
#import "MBLog.h"
#import "MBPrivateDecls.h"

@interface DisplaysExtra ()
@property (nonatomic, strong) UIImageView *iconView;
@property (nonatomic, strong) UILabel *brightLabel;
@property (nonatomic, strong) UISlider *brightSlider;
@property (nonatomic, strong) NSTimer *timer;
@property (nonatomic, assign) BOOL rotLocked;
@end

@implementation DisplaysExtra

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:CGRectMake(0, 0, 26.0f, MBMenuBarHeight())])) {
        _iconView = [[UIImageView alloc] initWithFrame:CGRectMake(4.0f, 3.0f, 18.0f, MBMenuBarHeight() - 6.0f)];
        _iconView.contentMode = UIViewContentModeScaleAspectFit;
        [self.menuExtraView addSubview:_iconView];
        [self _refresh];
        self.menu = [self _buildMenu];
        _timer = [NSTimer scheduledTimerWithTimeInterval:4.0 target:self selector:@selector(_refresh) userInfo:nil repeats:YES];
    }
    return self;
}

- (void)dealloc { [_timer invalidate]; }

- (void)setActiveHighlight:(BOOL)active { [self _refresh]; }

- (id)_lockManager {
    Class cls = MBClassNamed(@"SBOrientationLockManager");
    if (cls && [cls respondsToSelector:@selector(sharedInstance)]) return [cls sharedInstance];
    return nil;
}

- (BOOL)_readRotLocked {
    @try {
        id mgr = [self _lockManager];
        if (mgr) {
            if ([mgr respondsToSelector:@selector(isUserLocked)]) return [mgr isUserLocked];
            if ([mgr respondsToSelector:@selector(isLocked)]) return [mgr isLocked];
        }
    } @catch (NSException *ex) {}
    return _rotLocked;
}

- (void)_refresh {
    if (![NSThread isMainThread]) {
        [self performSelectorOnMainThread:@selector(_refresh) withObject:nil waitUntilDone:NO];
        return;
    }
    _rotLocked = [self _readRotLocked];
    NSString *sym = _rotLocked ? @"lock.rotation" : @"sun.max.fill";
    UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:13.0f weight:UIImageSymbolWeightMedium];
    UIImage *img = [UIImage systemImageNamed:sym withConfiguration:cfg];
    _iconView.image = [img imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    _iconView.tintColor = _rotLocked ? MBBigSurAccentBlue() : [MBTheme menuBarTextColor];
}

- (void)themeDidChange { [self _refresh]; }

- (void)menuWillOpen {
    [self _refresh];
    self.menu = [self _buildMenu];
}

- (MBMenu *)_buildMenu {
    MBMenu *m = [[MBMenu alloc] initWithTitle:@"显示器"];
    m.popoverStyle = YES;

    float br = MBGetSystemBrightness();

    UILabel *valLbl = nil;
    UISlider *sl = nil;
    UIView *sliderBox = MBBigSurMakeSliderControl(@"显示器",
                                                  @"sun.min.fill",
                                                  @"sun.max.fill",
                                                  (float)br, 0.02f, 1.0f,
                                                  self, @selector(_brightnessChanged:),
                                                  &valLbl, &sl);
    _brightLabel = valLbl;
    _brightSlider = sl;
    [m addItem:[MBMenuItem itemWithCustomView:sliderBox height:58.0f]];
    [m addItem:[MBMenuItem separatorItem]];

    BOOL darkOn = MBIsDarkModeEnabled();
    [m addBadgeItemWithTitle:@"深色模式"
                        icon:@"moon.fill"
                  badgeColor:(darkOn ? MBBigSurAccentBlue() : [UIColor systemGrayColor])
                    subtitle:(darkOn ? @"已开启" : @"关闭")
                      action:@selector(_toggleDark)
                      target:self];

    [m addBadgeItemWithTitle:@"锁定屏幕旋转"
                        icon:@"lock.rotation"
                  badgeColor:(_rotLocked ? [UIColor systemRedColor] : [UIColor systemGrayColor])
                    subtitle:(_rotLocked ? @"已锁定" : @"未锁定")
                      action:@selector(_toggleRotLock)
                      target:self];

    [m addItem:[MBMenuItem separatorItem]];
    [m addItemWithTitle:@"显示器偏好设置…" icon:@"gearshape" action:@selector(_openDisplayPrefs) target:self];
    return m;
}

- (void)_brightnessChanged:(UISlider *)slider {
    float v = MAX(0.02f, MIN(1.0f, slider.value));
    MBSetSystemBrightness(v);
    if (_brightLabel) _brightLabel.text = [NSString stringWithFormat:@"%d%%", (int)roundf((float)v * 100.0f)];
}

- (void)_toggleDark { MBSetDarkModeEnabled(!MBIsDarkModeEnabled()); }

- (void)_toggleRotLock {
    @try {
        id mgr = [self _lockManager];
        if (mgr) {
            if (_rotLocked && [mgr respondsToSelector:@selector(unlock)]) [mgr unlock];
            else if (!_rotLocked && [mgr respondsToSelector:@selector(lock)]) [mgr lock];
        }
    } @catch (NSException *ex) {}
    [self performSelector:@selector(_refresh) withObject:nil afterDelay:0.2];
}

- (void)_openDisplayPrefs { [[MBMenuBarController sharedController] showSystemPreferencesPane:@"display"]; }

@end
