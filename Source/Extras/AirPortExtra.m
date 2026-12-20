#import "MBMenuBarController.h"
#import "AirPortExtra.h"
#import "MBTheme.h"
#import "MBLog.h"
#import "MBPrivateDecls.h"

@interface AirPortExtra ()
@property (nonatomic, strong) UIImageView *iconView;
@property (nonatomic, strong) NSTimer *timer;
@property (nonatomic, assign) BOOL wifiOn;
@property (nonatomic, copy, nullable) NSString *ssid;
@end

@implementation AirPortExtra

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:CGRectMake(0, 0, 26.0f, MBMenuBarHeight())])) {
        _iconView = [[UIImageView alloc] initWithFrame:CGRectMake(4.0f, 3.0f, 18.0f, MBMenuBarHeight() - 6.0f)];
        _iconView.contentMode = UIViewContentModeScaleAspectFit;
        _iconView.tintColor = [MBTheme menuBarTextColor];
        [self.menuExtraView addSubview:_iconView];
        [self _refresh];
        self.menu = [self _buildMenu];
        _timer = [NSTimer scheduledTimerWithTimeInterval:5.0 target:self selector:@selector(_refresh) userInfo:nil repeats:YES];
    }
    return self;
}

- (void)dealloc { [_timer invalidate]; }

- (id)_wifiManager {
    Class wc = MBClassNamed(@"SBWiFiManager");
    if (wc && [wc respondsToSelector:@selector(sharedInstance)]) return [wc sharedInstance];
    return nil;
}

- (void)_refresh {
    if (![NSThread isMainThread]) {
        [self performSelectorOnMainThread:@selector(_refresh) withObject:nil waitUntilDone:NO];
        return;
    }
    @try {
        id mgr = [self _wifiManager];
        if (mgr) {
            _wifiOn = [mgr respondsToSelector:@selector(wiFiEnabled)] ? [mgr wiFiEnabled] : YES;
            _ssid = [mgr respondsToSelector:@selector(currentNetworkName)] ? [mgr currentNetworkName] : nil;
        } else {
            _wifiOn = YES;
            _ssid = nil;
        }
    } @catch (NSException *ex) {
        _wifiOn = YES;
        _ssid = nil;
    }

    NSString *sym = _wifiOn ? @"wifi" : @"wifi.slash";
    UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:13.5f weight:UIImageSymbolWeightMedium];
    UIImage *img = [UIImage systemImageNamed:sym withConfiguration:cfg];
    _iconView.image = [img imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    _iconView.tintColor = _wifiOn ? [MBTheme menuBarTextColor] : [MBTheme menuBarSecondaryTextColor];
}

- (void)setActiveHighlight:(BOOL)active {
    _iconView.tintColor = _wifiOn ? [MBTheme menuBarTextColor] : [MBTheme menuBarSecondaryTextColor];
}

- (void)themeDidChange { [self _refresh]; }

- (void)menuWillOpen {
    [self _refresh];
    self.menu = [self _buildMenu];
}

- (MBMenu *)_buildMenu {
    MBMenu *m = [[MBMenu alloc] initWithTitle:@"Wi-Fi"];
    m.popoverStyle = YES;

    UIView *hdr = MBBigSurMakeHeaderSwitchRow(@"Wi-Fi", _wifiOn, self, @selector(_wifiSwitchChanged:), nil);
    [m addItem:[MBMenuItem itemWithCustomView:hdr height:36.0f]];
    [m addItem:[MBMenuItem separatorItem]];

    if (_wifiOn && _ssid.length > 0) {
        [m addItem:[MBMenuItem headerItemWithTitle:@"首选网络"]];
        NSString *ip = MBPrimaryIPv4Address();
        MBMenuItem *net = [m addBadgeItemWithTitle:_ssid
                                              icon:@"wifi"
                                        badgeColor:MBBigSurAccentBlue()
                                          subtitle:[NSString stringWithFormat:@"已连接 · %@", ip]
                                            action:nil
                                            target:nil];
        net.trailingIconName = @"lock.fill";
        net.enabled = NO;
        [m addItem:[MBMenuItem separatorItem]];
    } else if (_wifiOn) {
        MBMenuItem *disc = [m addBadgeItemWithTitle:@"未连接到网络"
                                               icon:@"wifi.exclamationmark"
                                         badgeColor:[UIColor systemGrayColor]
                                           subtitle:@"点击下方偏好设置选择网络"
                                             action:@selector(_openWifiPrefs)
                                             target:self];
        disc.enabled = YES;
        [m addItem:[MBMenuItem separatorItem]];
    }

    BOOL airOn = MBIsAirplaneModeEnabled();
    UIColor *airColor = airOn ? [UIColor systemOrangeColor] : [UIColor systemGrayColor];
    MBMenuItem *airItem = [m addBadgeItemWithTitle:@"飞行模式"
                                              icon:@"airplane"
                                        badgeColor:airColor
                                          subtitle:(airOn ? @"已开启" : @"关闭")
                                            action:@selector(_toggleAirplane)
                                            target:self];
    airItem.enabled = YES;

    [m addItem:[MBMenuItem separatorItem]];
    [m addItemWithTitle:@"网络偏好设置…" icon:@"gearshape" action:@selector(_openWifiPrefs) target:self];
    return m;
}

- (void)_bgSetWifi:(NSNumber *)flag {
    @autoreleasepool {
        @try {
            id mgr = [self _wifiManager];
            if (mgr && [mgr respondsToSelector:@selector(setWiFiEnabled:)]) {
                [mgr setWiFiEnabled:flag.boolValue];
            }
        } @catch (NSException *ex) {
            MBLog(@"_bgSetWifi exception: %@", ex);
        }
        [self performSelectorOnMainThread:@selector(_refresh) withObject:nil waitUntilDone:NO];
    }
}

- (void)_wifiSwitchChanged:(UISwitch *)sw {
    _wifiOn = sw.isOn;
    [NSThread detachNewThreadSelector:@selector(_bgSetWifi:) toTarget:self withObject:@(_wifiOn)];
}

- (void)_toggleAirplane {
    MBSetAirplaneModeEnabled(!MBIsAirplaneModeEnabled());
    [self performSelector:@selector(_refresh) withObject:nil afterDelay:0.6];
}

- (void)_openWifiPrefs { [[MBMenuBarController sharedController] showSystemPreferencesPane:@"network"]; }

@end
