#import "MBMenuBarController.h"
#import "AppleVPNExtra.h"
#import "MBTheme.h"
#import "MBLog.h"

@interface MBVPNIconView : UIView
@property (nonatomic, assign) BOOL connected;
@property (nonatomic, strong) UIColor *strokeColor;
@end

@implementation MBVPNIconView

- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx) return;
    UIColor *c = self.strokeColor ?: [UIColor labelColor];
    [c setStroke];
    [c setFill];

    CGFloat w = 17.0f;
    CGFloat h = 11.0f;
    CGFloat x = (rect.size.width - w) * 0.5f;
    CGFloat y = (rect.size.height - h) * 0.5f;
    CGRect box = CGRectMake(x, y, w, h);

    UIBezierPath *pill = [UIBezierPath bezierPathWithRoundedRect:box cornerRadius:3.0f];
    pill.lineWidth = 1.25f;
    if (self.connected) {
        [pill fill];
        UIColor *inner = [MBTheme isDark] ? [UIColor blackColor] : [UIColor whiteColor];
        [inner setStroke];
        CGContextSetLineWidth(ctx, 1.2f);
        CGContextSetLineCap(ctx, kCGLineCapRound);
        CGContextMoveToPoint(ctx, x + 3.2f, y + 3.6f);
        CGContextAddLineToPoint(ctx, x + w - 3.2f, y + 3.6f);
        CGContextMoveToPoint(ctx, x + 5.2f, y + 5.6f);
        CGContextAddLineToPoint(ctx, x + w - 3.2f, y + 5.6f);
        CGContextMoveToPoint(ctx, x + 3.2f, y + 7.6f);
        CGContextAddLineToPoint(ctx, x + w - 5.2f, y + 7.6f);
        CGContextStrokePath(ctx);
    } else {
        [pill stroke];
        CGContextSetLineWidth(ctx, 1.1f);
        CGContextSetLineCap(ctx, kCGLineCapRound);
        CGContextMoveToPoint(ctx, x + 3.5f, y + 4.0f);
        CGContextAddLineToPoint(ctx, x + w - 3.5f, y + 4.0f);
        CGContextMoveToPoint(ctx, x + 3.5f, y + 7.0f);
        CGContextAddLineToPoint(ctx, x + w - 3.5f, y + 7.0f);
        CGContextStrokePath(ctx);
    }
}

@end

@interface AppleVPNExtra ()
@property (nonatomic, strong) MBVPNIconView *iconView;
@property (nonatomic, strong) UILabel *timerLabel;
@property (nonatomic, strong) NSTimer *timer;
@property (nonatomic, assign) BOOL vpnConnected;
@property (nonatomic, assign) BOOL showTimer;
@property (nonatomic, copy, nullable) NSString *vpnIface;
@property (nonatomic, copy, nullable) NSString *vpnIP;
@property (nonatomic, strong, nullable) NSDate *connectedSince;
@end

@implementation AppleVPNExtra

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:CGRectMake(0, 0, 24.0f, MBMenuBarHeight())])) {
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        _showTimer = ([ud objectForKey:@"MBVPNShowTimer"] != nil) ? [ud boolForKey:@"MBVPNShowTimer"] : YES;

        _iconView = [[MBVPNIconView alloc] initWithFrame:CGRectMake(0, 0, 24.0f, MBMenuBarHeight())];
        _iconView.backgroundColor = [UIColor clearColor];
        [self.menuExtraView addSubview:_iconView];

        _timerLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _timerLabel.font = [UIFont monospacedDigitSystemFontOfSize:11.5f weight:UIFontWeightMedium];
        _timerLabel.textColor = [MBTheme menuBarTextColor];
        _timerLabel.hidden = YES;
        [self.menuExtraView addSubview:_timerLabel];

        [self _refresh];
        self.menu = [self _buildMenu];
        _timer = [NSTimer scheduledTimerWithTimeInterval:2.0 target:self selector:@selector(_refresh) userInfo:nil repeats:YES];
    }
    return self;
}

- (void)dealloc { [_timer invalidate]; }

- (NSString *)_formattedElapsed {
    if (!self.connectedSince) return @"00:00:00";
    NSInteger sec = MAX(0, (NSInteger)[[NSDate date] timeIntervalSinceDate:self.connectedSince]);
    return [NSString stringWithFormat:@"%02ld:%02ld:%02ld", (long)(sec / 3600), (long)((sec % 3600) / 60), (long)(sec % 60)];
}

- (void)_refresh {
    if (![NSThread isMainThread]) {
        [self performSelectorOnMainThread:@selector(_refresh) withObject:nil waitUntilDone:NO];
        return;
    }
    NSString *iface = nil;
    NSString *ip = nil;
    BOOL nowConn = MBIsVPNConnected(&iface, &ip);

    if (nowConn && !self.vpnConnected) self.connectedSince = [NSDate date];
    else if (!nowConn) self.connectedSince = nil;
    self.vpnConnected = nowConn;
    self.vpnIface = iface;
    self.vpnIP = ip;

    _iconView.connected = nowConn;
    _iconView.strokeColor = nowConn ? [MBTheme menuBarTextColor] : [MBTheme menuBarSecondaryTextColor];
    [_iconView setNeedsDisplay];

    CGFloat h = MBMenuBarHeight();
    if (nowConn && self.showTimer) {
        NSString *txt = [self _formattedElapsed];
        _timerLabel.text = txt;
        _timerLabel.hidden = NO;
        CGSize ts = [txt sizeWithAttributes:@{NSFontAttributeName: _timerLabel.font}];
        CGFloat textW = ceil(ts.width) + 2.0f;
        _iconView.frame = CGRectMake(2.0f, 0, 22.0f, h);
        _timerLabel.frame = CGRectMake(25.0f, 0, textW, h);
        CGFloat totalW = 25.0f + textW + 4.0f;
        if (fabs(CGRectGetWidth(self.menuExtraView.bounds) - totalW) > 1.5f) {
            self.menuExtraView.frame = CGRectMake(0, 0, totalW, h);
            if (self.statusItem) [self.statusItem _adjustLength];
        }
    } else {
        _timerLabel.hidden = YES;
        _iconView.frame = CGRectMake(0, 0, 24.0f, h);
        if (fabs(CGRectGetWidth(self.menuExtraView.bounds) - 24.0f) > 1.5f) {
            self.menuExtraView.frame = CGRectMake(0, 0, 24.0f, h);
            if (self.statusItem) [self.statusItem _adjustLength];
        }
    }
}

- (void)setActiveHighlight:(BOOL)active {
    _timerLabel.textColor = [MBTheme menuBarTextColor];
    _iconView.strokeColor = self.vpnConnected ? [MBTheme menuBarTextColor] : [MBTheme menuBarSecondaryTextColor];
    [_iconView setNeedsDisplay];
}

- (void)themeDidChange {
    _timerLabel.textColor = [MBTheme menuBarTextColor];
    [self _refresh];
}

- (void)menuWillOpen {
    [self _refresh];
    self.menu = [self _buildMenu];
}

- (MBMenu *)_buildMenu {
    MBMenu *m = [[MBMenu alloc] initWithTitle:@"VPN"];
    m.popoverStyle = YES;

    [m addItem:[MBMenuItem headerItemWithTitle:@"VPN 状态"]];
    if (self.vpnConnected) {
        NSString *sub = self.vpnIP.length > 0
            ? [NSString stringWithFormat:@"%@ · %@ · %@", self.vpnIface ?: @"utun", self.vpnIP, [self _formattedElapsed]]
            : [NSString stringWithFormat:@"已连接 · %@", [self _formattedElapsed]];
        MBMenuItem *st = [m addBadgeItemWithTitle:@"VPN 已连接"
                                             icon:@"lock.shield.fill"
                                       badgeColor:[UIColor systemGreenColor]
                                         subtitle:sub
                                           action:nil
                                           target:nil];
        st.enabled = NO;
    } else {
        MBMenuItem *st = [m addBadgeItemWithTitle:@"VPN 未连接"
                                             icon:@"shield.slash"
                                       badgeColor:[UIColor systemGrayColor]
                                         subtitle:@"前往系统设置连接 VPN"
                                           action:@selector(_openVPNPrefs)
                                           target:self];
        st.enabled = YES;
    }

    [m addItem:[MBMenuItem separatorItem]];

    MBMenuItem *showTimeItem = [m addItemWithTitle:@"显示已连接时间" icon:@"clock" action:@selector(_toggleShowTimer) target:self];
    showTimeItem.state = self.showTimer ? 1 : 0;

    [m addItemWithTitle:@"刷新 VPN 状态" icon:@"arrow.clockwise" action:@selector(_refresh) target:self];

    [m addItem:[MBMenuItem separatorItem]];
    [m addItemWithTitle:@"网络偏好设置…" icon:@"gearshape" action:@selector(_openVPNPrefs) target:self];
    return m;
}

- (void)_toggleShowTimer {
    self.showTimer = !self.showTimer;
    [[NSUserDefaults standardUserDefaults] setBool:self.showTimer forKey:@"MBVPNShowTimer"];
    [self _refresh];
}

- (void)_openVPNPrefs { [[MBMenuBarController sharedController] showSystemPreferencesPane:@"network"]; }

@end
