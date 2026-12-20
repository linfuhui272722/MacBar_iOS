#import "MBMenuBarController.h"
#import "BatteryExtra.h"
#import "MBTheme.h"
#import "MBLog.h"

@interface MBBigSurBatteryView : UIView
@property (nonatomic, assign) CGFloat level;
@property (nonatomic, assign) BOOL charging;
@property (nonatomic, assign) BOOL lowPower;
@end

@implementation MBBigSurBatteryView

- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx) return;

    UIColor *fg = [MBTheme menuBarTextColor];
    CGFloat bw = 21.0f;
    CGFloat bh = 10.5f;
    CGFloat bx = (rect.size.width - (bw + 2.5f)) * 0.5f;
    CGFloat by = (rect.size.height - bh) * 0.5f;

    // Authentic macOS Big Sur pill-rounded battery shell (3pt corners)
    CGRect body = CGRectMake(bx, by, bw, bh);
    UIBezierPath *outline = [UIBezierPath bezierPathWithRoundedRect:body cornerRadius:3.0f];
    outline.lineWidth = 1.0f;
    [[fg colorWithAlphaComponent:0.55f] setStroke];
    [outline stroke];

    CGRect nub = CGRectMake(bx + bw + 1.0f, by + 3.2f, 1.5f, 4.1f);
    UIBezierPath *nubPath = [UIBezierPath bezierPathWithRoundedRect:nub cornerRadius:0.75f];
    [[fg colorWithAlphaComponent:0.55f] setFill];
    [nubPath fill];

    CGFloat lvl = MAX(0.0f, MIN(1.0f, self.level));
    CGFloat maxInnerW = bw - 3.6f;
    CGFloat innerW = MAX(2.0f, maxInnerW * lvl);
    CGRect fillRect = CGRectMake(bx + 1.8f, by + 1.8f, innerW, bh - 3.6f);
    UIColor *fillColor = fg;
    if (self.charging) fillColor = [UIColor systemGreenColor];
    else if (self.lowPower) fillColor = [UIColor systemYellowColor];
    else if (lvl <= 0.20f) fillColor = [UIColor systemRedColor];
    [fillColor setFill];
    UIBezierPath *fillPath = [UIBezierPath bezierPathWithRoundedRect:fillRect cornerRadius:1.6f];
    [fillPath fill];

    if (self.charging) {
        CGFloat cx = bx + bw * 0.5f;
        CGFloat cy = by + bh * 0.5f;
        UIBezierPath *bolt = [UIBezierPath bezierPath];
        [bolt moveToPoint:CGPointMake(cx + 1.2f, cy - 3.6f)];
        [bolt addLineToPoint:CGPointMake(cx - 2.2f, cy + 0.4f)];
        [bolt addLineToPoint:CGPointMake(cx + 0.1f, cy + 0.4f)];
        [bolt addLineToPoint:CGPointMake(cx - 1.2f, cy + 3.6f)];
        [bolt addLineToPoint:CGPointMake(cx + 2.2f, cy - 0.4f)];
        [bolt addLineToPoint:CGPointMake(cx - 0.1f, cy - 0.4f)];
        [bolt closePath];
        UIColor *boltColor = [MBTheme isDark] ? [UIColor blackColor] : [UIColor whiteColor];
        [boltColor setFill];
        [bolt fill];
    }
}

@end

@interface BatteryExtra ()
@property (nonatomic, strong) MBBigSurBatteryView *batteryView;
@property (nonatomic, strong) UILabel *pctLabel;
@property (nonatomic, strong) NSTimer *timer;
@property (nonatomic, assign) BOOL showPercentage;
@end

@implementation BatteryExtra

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:CGRectMake(0, 0, 58.0f, MBMenuBarHeight())])) {
        UIDevice *d = [UIDevice currentDevice];
        d.batteryMonitoringEnabled = YES;

        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        _showPercentage = ([ud objectForKey:@"MBBatteryShowPct"] != nil) ? [ud boolForKey:@"MBBatteryShowPct"] : YES;

        _pctLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _pctLabel.font = [UIFont monospacedDigitSystemFontOfSize:11.5f weight:UIFontWeightMedium];
        _pctLabel.textColor = [MBTheme menuBarTextColor];
        _pctLabel.textAlignment = NSTextAlignmentRight;
        [self.menuExtraView addSubview:_pctLabel];

        _batteryView = [[MBBigSurBatteryView alloc] initWithFrame:CGRectZero];
        _batteryView.backgroundColor = [UIColor clearColor];
        [self.menuExtraView addSubview:_batteryView];

        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(_refresh)
                                                     name:UIDeviceBatteryLevelDidChangeNotification object:nil];
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(_refresh)
                                                     name:UIDeviceBatteryStateDidChangeNotification object:nil];
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(_refresh)
                                                     name:NSProcessInfoPowerStateDidChangeNotification object:nil];

        [self _refresh];
        self.menu = [self _buildMenu];
        _timer = [NSTimer scheduledTimerWithTimeInterval:30.0 target:self selector:@selector(_refresh) userInfo:nil repeats:YES];
    }
    return self;
}

- (void)dealloc {
    [_timer invalidate];
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)setActiveHighlight:(BOOL)active { }

- (void)_refresh {
    if (![NSThread isMainThread]) {
        [self performSelectorOnMainThread:@selector(_refresh) withObject:nil waitUntilDone:NO];
        return;
    }
    UIDevice *d = [UIDevice currentDevice];
    float level = d.batteryLevel;
    int pct = (level < 0.0f) ? 100 : (int)roundf(level * 100.0f);
    BOOL charging = (d.batteryState == UIDeviceBatteryStateCharging || d.batteryState == UIDeviceBatteryStateFull);

    _batteryView.level = (level < 0.0f) ? 1.0f : level;
    _batteryView.charging = charging;
    _batteryView.lowPower = MBIsLowPowerModeEnabled();
    [_batteryView setNeedsDisplay];

    CGFloat h = MBMenuBarHeight();
    if (self.showPercentage) {
        NSString *txt = (level < 0.0f) ? @"--%" : [NSString stringWithFormat:@"%d%%", pct];
        _pctLabel.text = txt;
        _pctLabel.hidden = NO;
        CGSize ts = [txt sizeWithAttributes:@{NSFontAttributeName: _pctLabel.font}];
        CGFloat textW = ceil(ts.width) + 2.0f;
        _pctLabel.frame = CGRectMake(4.0f, 0, textW, h);
        _batteryView.frame = CGRectMake(4.0f + textW + 4.0f, 0, 25.0f, h);
        self.menuExtraView.frame = CGRectMake(0, 0, 4.0f + textW + 4.0f + 25.0f + 4.0f, h);
    } else {
        _pctLabel.hidden = YES;
        _batteryView.frame = CGRectMake(3.0f, 0, 25.0f, h);
        self.menuExtraView.frame = CGRectMake(0, 0, 31.0f, h);
    }
    if (self.statusItem) [self.statusItem _adjustLength];
}

- (void)themeDidChange {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    self.showPercentage = ([ud objectForKey:@"MBBatteryShowPct"] != nil) ? [ud boolForKey:@"MBBatteryShowPct"] : YES;
    _pctLabel.textColor = [MBTheme menuBarTextColor];
    [self _refresh];
}

- (void)menuWillOpen {
    [self _refresh];
    self.menu = [self _buildMenu];
}

- (MBMenu *)_buildMenu {
    MBMenu *m = [[MBMenu alloc] initWithTitle:@"电池"];
    m.popoverStyle = YES;

    UIDevice *d = [UIDevice currentDevice];
    int pct = (d.batteryLevel < 0.0f) ? 100 : (int)roundf(d.batteryLevel * 100.0f);
    BOOL plugged = (d.batteryState == UIDeviceBatteryStateCharging || d.batteryState == UIDeviceBatteryStateFull);

    // Big Sur Battery Header (Battery + large right-aligned %)
    UIView *hdr = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 244.0f, 40.0f)];
    UILabel *tLbl = [[UILabel alloc] initWithFrame:CGRectMake(0, 2.0f, 160.0f, 18.0f)];
    tLbl.font = [UIFont systemFontOfSize:14.0f weight:UIFontWeightSemibold];
    tLbl.textColor = [MBTheme menuBarTextColor];
    tLbl.text = @"电池";
    [hdr addSubview:tLbl];

    UILabel *pLbl = [[UILabel alloc] initWithFrame:CGRectMake(164.0f, 2.0f, 80.0f, 18.0f)];
    pLbl.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    pLbl.font = [UIFont monospacedDigitSystemFontOfSize:14.0f weight:UIFontWeightMedium];
    pLbl.textColor = [MBTheme menuBarSecondaryTextColor];
    pLbl.textAlignment = NSTextAlignmentRight;
    pLbl.text = [NSString stringWithFormat:@"%d%%", pct];
    [hdr addSubview:pLbl];

    UILabel *subLbl = [[UILabel alloc] initWithFrame:CGRectMake(0, 22.0f, 244.0f, 15.0f)];
    subLbl.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    subLbl.font = [UIFont systemFontOfSize:11.5f weight:UIFontWeightRegular];
    subLbl.textColor = [MBTheme menuBarSecondaryTextColor];
    NSString *stateDesc = (d.batteryState == UIDeviceBatteryStateCharging) ? @"正在充电" :
                          ((d.batteryState == UIDeviceBatteryStateFull) ? @"已充满" : @"使用电池供电");
    subLbl.text = [NSString stringWithFormat:@"电源：%@ · %@", (plugged ? @"电源适配器" : @"电池"), stateDesc];
    [hdr addSubview:subLbl];
    [m addItem:[MBMenuItem itemWithCustomView:hdr height:42.0f]];

    [m addItem:[MBMenuItem separatorItem]];

    BOOL lpm = MBIsLowPowerModeEnabled();
    [m addBadgeItemWithTitle:@"低电量模式"
                        icon:@"battery.25"
                  badgeColor:(lpm ? [UIColor systemYellowColor] : [UIColor systemGrayColor])
                    subtitle:(lpm ? @"已开启" : @"关闭")
                      action:@selector(_toggleLPM)
                      target:self];

    MBMenuItem *pctToggle = [m addItemWithTitle:@"在菜单栏中显示百分比" icon:@"percent" action:@selector(_togglePct) target:self];
    pctToggle.state = self.showPercentage ? 1 : 0;

    [m addItem:[MBMenuItem separatorItem]];
    [m addItemWithTitle:@"电池偏好设置…" icon:@"gearshape" action:@selector(_openBatteryPrefs) target:self];
    return m;
}

- (void)_toggleLPM {
    MBSetLowPowerModeEnabled(!MBIsLowPowerModeEnabled());
    [self performSelector:@selector(_refresh) withObject:nil afterDelay:0.4];
}

- (void)_togglePct {
    self.showPercentage = !self.showPercentage;
    [[NSUserDefaults standardUserDefaults] setBool:self.showPercentage forKey:@"MBBatteryShowPct"];
    [self _refresh];
}

- (void)_openBatteryPrefs { [[MBMenuBarController sharedController] showSystemPreferencesPane:@"battery"]; }

@end
