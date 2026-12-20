#import "MBAppMenuController.h"
#import "MBLog.h"
#import "MBPrivateDecls.h"
#import "MBMenuBarController.h"

@interface MBAppMenuController ()
@property (nonatomic, copy) NSString *frontBundleID;
@property (nonatomic, copy) NSString *frontDisplayName;
@property (nonatomic, strong) NSMutableArray<NSDictionary<NSString *, NSString *> *> *recentApps;
@end

@implementation MBAppMenuController

- (instancetype)init {
    if ((self = [super init])) {
        _frontBundleID = @"com.apple.springboard";
        _frontDisplayName = @"访达";
        _recentApps = [NSMutableArray array];
    }
    return self;
}

- (void)setFrontmostApplication:(NSString *)bundleID name:(NSString *)name {
    NSString *bid = (bundleID.length > 0) ? [bundleID copy] : @"com.apple.springboard";
    NSString *disp = (name.length > 0) ? [name copy] : @"访达";
    _frontBundleID = bid;
    _frontDisplayName = disp;

    if (![bid isEqualToString:@"com.apple.springboard"]) {
        NSInteger existingIdx = NSNotFound;
        for (NSInteger i = 0; i < (NSInteger)_recentApps.count; i++) {
            if ([_recentApps[i][@"bid"] isEqualToString:bid]) {
                existingIdx = i;
                break;
            }
        }
        if (existingIdx != NSNotFound) {
            [_recentApps removeObjectAtIndex:existingIdx];
        }
        [_recentApps insertObject:@{@"bid": bid, @"name": disp} atIndex:0];
        if (_recentApps.count > 6) {
            [_recentApps removeLastObject];
        }
    }
}

#pragma mark -  Apple Menu (macOS Big Sur)

- (MBMenu *)buildAppleMenu {
    MBMenu *m = [[MBMenu alloc] initWithTitle:@"Apple"];
    [m addItemWithTitle:@"关于本机" icon:@"info.circle" action:@selector(_aboutThisDevice) target:self];
    [m addItem:[MBMenuItem separatorItem]];
    [m addItemWithTitle:@"系统偏好设置…" icon:@"gearshape" shortcut:@"⌘," action:@selector(_openSettings) target:self];
    [m addItemWithTitle:@"App Store…" icon:@"bag" action:@selector(_openAppStore) target:self];
    [m addItem:[MBMenuItem separatorItem]];

    if (_recentApps.count > 0) {
        [m addItem:[MBMenuItem headerItemWithTitle:@"最近使用的项目"]];
        NSInteger count = MIN((NSInteger)_recentApps.count, 4);
        for (NSInteger i = 0; i < count; i++) {
            NSDictionary *info = _recentApps[i];
            MBMenuItem *it = [m addItemWithTitle:info[@"name"]
                                            icon:@"app.dashed"
                                          action:@selector(_openRecentApp:)
                                          target:self];
            it.representedObject = info[@"bid"];
        }
        [m addItem:[MBMenuItem separatorItem]];
    }

    [m addItemWithTitle:[NSString stringWithFormat:@"强制退出 %@…", _frontDisplayName]
                   icon:@"xmark.octagon"
               shortcut:@"⌥⌘⎋"
                 action:@selector(_forceQuitPrompt)
                 target:self];
    [m addItem:[MBMenuItem separatorItem]];
    [m addItemWithTitle:@"锁定屏幕" icon:@"lock.fill" shortcut:@"⌃⌘Q" action:@selector(_lockScreen) target:self];
    [m addItemWithTitle:@"重新启动…" icon:@"arrow.clockwise" action:@selector(_promptRespring) target:self];
    [m addItem:[MBMenuItem separatorItem]];

    MBMenuBarController *ctrl = [MBMenuBarController sharedController];
    MBMenuItem *shiftItem = [m addItemWithTitle:@"软件窗口下移避让菜单栏" icon:@"macwindow" action:@selector(_toggleAppShift) target:self];
    shiftItem.state = ctrl.isAppShiftBelowBarEnabled ? 1 : 0;

    MBMenuItem *autoHideItem = [m addItemWithTitle:@"在 App 内自动隐藏菜单栏" icon:@"arrow.up.to.line" action:@selector(_toggleAutoHideInApps) target:self];
    autoHideItem.state = ctrl.isAutoHideInAppsEnabled ? 1 : 0;

    MBMenuItem *blockItem = [m addItemWithTitle:@"禁止顶部系统下拉" icon:@"hand.raised" action:@selector(_toggleBlockPullDown) target:self];
    blockItem.state = ctrl.isBlockTopPullDownEnabled ? 1 : 0;

    BOOL below = ctrl.isBelowStatusBar;
    [m addItemWithTitle:(below ? @"菜单栏位置：覆盖顶部" : @"菜单栏位置：状态栏下方")
                   icon:@"menubar.rectangle"
                 action:@selector(_toggleBarPosition)
                 target:self];
    [m addItemWithTitle:@"暂时隐藏菜单栏 (1 分钟)" icon:@"eye.slash" action:@selector(_tempHideBar) target:self];
    return m;
}

#pragma mark - Active App Menu

- (MBMenu *)buildAppMenu {
    NSString *name = _frontDisplayName.length > 0 ? _frontDisplayName : @"访达";
    MBMenu *m = [[MBMenu alloc] initWithTitle:name];
    [m addItemWithTitle:[NSString stringWithFormat:@"关于 %@", name] icon:@"info.circle" action:@selector(_aboutFrontApp) target:self];
    [m addItem:[MBMenuItem separatorItem]];
    [m addItemWithTitle:@"偏好设置…" icon:@"slider.horizontal.3" shortcut:@"⌘," action:@selector(_openSettings) target:self];
    [m addItem:[MBMenuItem separatorItem]];

    BOOL isHome = [_frontBundleID isEqualToString:@"com.apple.springboard"];
    MBMenuItem *hideItem = [m addItemWithTitle:[NSString stringWithFormat:@"隐藏 %@", name]
                                          icon:@"eye.slash"
                                      shortcut:@"⌘H"
                                        action:@selector(_goHome)
                                        target:self];
    hideItem.enabled = !isHome;
    [m addItemWithTitle:@"全部显示" icon:@"macwindow.on.rectangle" action:@selector(_goHome) target:self];
    return m;
}

#pragma mark - File / Edit / View / Go / Window / Help Menus

- (MBMenu *)buildFileMenu {
    MBMenu *m = [[MBMenu alloc] initWithTitle:@"文件"];
    [m addItemWithTitle:@"新建访达窗口 (文件)" icon:@"folder.badge.plus" shortcut:@"⌘N" action:@selector(_openFilesApp) target:self];
    [m addItemWithTitle:@"打开 Filza" icon:@"doc.text.magnifyingglass" shortcut:@"⇧⌘F" action:@selector(_openFilza) target:self];
    [m addItem:[MBMenuItem separatorItem]];
    [m addItemWithTitle:@"新建备忘录" icon:@"square.and.pencil" action:@selector(_openNotes) target:self];
    [m addItemWithTitle:@"打开照片" icon:@"photo.on.rectangle" action:@selector(_openPhotos) target:self];
    [m addItem:[MBMenuItem separatorItem]];
    [m addItemWithTitle:@"截取屏幕" icon:@"camera.viewfinder" shortcut:@"⇧⌘3" action:@selector(_takeScreenshot) target:self];
    return m;
}

- (MBMenu *)buildEditMenu {
    MBMenu *m = [[MBMenu alloc] initWithTitle:@"编辑"];
    NSString *pb = [UIPasteboard generalPasteboard].string;
    NSString *preview = (pb.length > 0)
        ? [NSString stringWithFormat:@"剪贴板：%@", (pb.length > 16 ? [[pb substringToIndex:16] stringByAppendingString:@"…"] : pb)]
        : @"剪贴板：空";
    [m addItem:[MBMenuItem headerItemWithTitle:preview]];
    [m addItemWithTitle:@"拷贝本机 IP 地址" icon:@"network" shortcut:@"⌘C" action:@selector(_copyIP) target:self];
    [m addItemWithTitle:@"清空剪贴板" icon:@"trash" action:@selector(_clearPasteboard) target:self];
    [m addItem:[MBMenuItem separatorItem]];
    [m addItemWithTitle:@"键盘偏好设置…" icon:@"keyboard" action:@selector(_openKeyboardPrefs) target:self];
    return m;
}

- (MBMenu *)buildViewMenu {
    MBMenu *m = [[MBMenu alloc] initWithTitle:@"显示"];

    MBMenuItem *darkItem = [m addItemWithTitle:@"深色外观" icon:@"moon.fill" action:@selector(_toggleDarkMode) target:self];
    darkItem.state = MBIsDarkModeEnabled() ? 1 : 0;

    BOOL rotLocked = NO;
    @try {
        Class cls = MBClassNamed(@"SBOrientationLockManager");
        if (cls && [cls respondsToSelector:@selector(sharedInstance)]) {
            id mgr = [cls sharedInstance];
            if ([mgr respondsToSelector:@selector(isUserLocked)]) rotLocked = [mgr isUserLocked];
            else if ([mgr respondsToSelector:@selector(isLocked)]) rotLocked = [mgr isLocked];
        }
    } @catch (NSException *ex) {}
    MBMenuItem *rotItem = [m addItemWithTitle:@"锁定屏幕旋转" icon:@"lock.rotation" action:@selector(_toggleRotationLock) target:self];
    rotItem.state = rotLocked ? 1 : 0;

    MBMenuItem *lpmItem = [m addItemWithTitle:@"低电量模式" icon:@"battery.25" action:@selector(_toggleLowPower) target:self];
    lpmItem.state = MBIsLowPowerModeEnabled() ? 1 : 0;

    MBMenuItem *airItem = [m addItemWithTitle:@"飞行模式" icon:@"airplane" action:@selector(_toggleAirplane) target:self];
    airItem.state = MBIsAirplaneModeEnabled() ? 1 : 0;

    [m addItem:[MBMenuItem separatorItem]];
    [m addItemWithTitle:@"显示器偏好设置…" icon:@"display" action:@selector(_openDisplayPrefs) target:self];
    return m;
}

- (MBMenu *)buildGoMenu {
    MBMenu *m = [[MBMenu alloc] initWithTitle:@"前往"];
    [m addItemWithTitle:@"桌面" icon:@"desktopcomputer" shortcut:@"⇧⌘D" action:@selector(_goHome) target:self];
    [m addItem:[MBMenuItem separatorItem]];
    [m addItemWithTitle:@"Safari 浏览器" icon:@"safari" action:@selector(_openSafari) target:self];
    [m addItemWithTitle:@"文件" icon:@"folder" shortcut:@"⇧⌘O" action:@selector(_openFilesApp) target:self];
    [m addItemWithTitle:@"照片" icon:@"photo" action:@selector(_openPhotos) target:self];
    [m addItemWithTitle:@"系统偏好设置" icon:@"gearshape" action:@selector(_openSettings) target:self];
    [m addItem:[MBMenuItem separatorItem]];
    [m addItemWithTitle:@"Sileo" icon:@"shippingbox" action:@selector(_openSileo) target:self];
    [m addItemWithTitle:@"Filza" icon:@"externaldrive" action:@selector(_openFilza) target:self];
    return m;
}

- (MBMenu *)buildWindowMenu {
    MBMenu *m = [[MBMenu alloc] initWithTitle:@"窗口"];
    [m addItemWithTitle:@"最小化" icon:@"minus.square" shortcut:@"⌘M" action:@selector(_goHome) target:self];
    [m addItem:[MBMenuItem separatorItem]];
    [m addItemWithTitle:@"锁定屏幕" icon:@"lock.fill" shortcut:@"⌃⌘Q" action:@selector(_lockScreen) target:self];
    return m;
}

- (MBMenu *)buildHelpMenu {
    MBMenu *m = [[MBMenu alloc] initWithTitle:@"帮助"];
    [m addItemWithTitle:@"关于本机" icon:@"questionmark.circle" action:@selector(_aboutThisDevice) target:self];
    [m addItem:[MBMenuItem separatorItem]];
    [m addItemWithTitle:@"系统偏好设置…" icon:@"gearshape" action:@selector(_openSettings) target:self];
    return m;
}

#pragma mark - Actions

- (void)_aboutThisDevice {
    [[MBMenuBarController sharedController] showAboutThisDevice];
}

- (void)_aboutFrontApp {
    NSString *msg = [NSString stringWithFormat:@"名称：%@\n标识符：%@", _frontDisplayName, _frontBundleID];
    [[MBMenuBarController sharedController] showModalTitle:[NSString stringWithFormat:@"关于 %@", _frontDisplayName]
                                                   message:msg
                                              confirmTitle:nil
                                                    target:nil
                                                    action:nil];
}

- (void)_copyIP { [UIPasteboard generalPasteboard].string = MBPrimaryIPv4Address(); }
- (void)_clearPasteboard { [UIPasteboard generalPasteboard].string = @""; }

- (void)_openRecentApp:(MBMenuItem *)item {
    NSString *bid = item.representedObject;
    if ([bid isKindOfClass:[NSString class]] && bid.length > 0) MBOpenApplication(bid);
}

- (void)_forceQuitPrompt {
    if ([_frontBundleID isEqualToString:@"com.apple.springboard"]) {
        [self _promptRespring];
        return;
    }
    [[MBMenuBarController sharedController] showModalTitle:@"强制退出应用程序"
                                                   message:[NSString stringWithFormat:@"确定要退出“%@”并返回主屏幕吗？", _frontDisplayName]
                                              confirmTitle:@"强制退出"
                                                    target:self
                                                    action:@selector(_goHome)];
}

- (void)_openSettings { [[MBMenuBarController sharedController] showSystemPreferencesPane:@"home"]; }
- (void)_openDisplayPrefs { [[MBMenuBarController sharedController] showSystemPreferencesPane:@"display"]; }
- (void)_openKeyboardPrefs { [[MBMenuBarController sharedController] showSystemPreferencesPane:@"general"]; }
- (void)_openAppStore { MBOpenApplication(@"com.apple.AppStore"); }
- (void)_openFilesApp { MBOpenApplication(@"com.apple.DocumentsApp"); }
- (void)_openPhotos { MBOpenApplication(@"com.apple.mobileslideshow"); }
- (void)_openNotes { MBOpenApplication(@"com.apple.mobilenotes"); }
- (void)_openSafari { MBOpenApplication(@"com.apple.mobilesafari"); }
- (void)_openSileo { MBOpenApplication(@"org.coolstar.SileoStore"); }
- (void)_openFilza { MBOpenApplication(@"com.tigisoftware.Filza"); }

- (void)_toggleDarkMode { MBSetDarkModeEnabled(!MBIsDarkModeEnabled()); }
- (void)_toggleLowPower { MBSetLowPowerModeEnabled(!MBIsLowPowerModeEnabled()); }
- (void)_toggleAirplane { MBSetAirplaneModeEnabled(!MBIsAirplaneModeEnabled()); }

- (void)_toggleRotationLock {
    @try {
        Class cls = MBClassNamed(@"SBOrientationLockManager");
        if (cls && [cls respondsToSelector:@selector(sharedInstance)]) {
            id mgr = [cls sharedInstance];
            BOOL locked = NO;
            if ([mgr respondsToSelector:@selector(isUserLocked)]) locked = [mgr isUserLocked];
            else if ([mgr respondsToSelector:@selector(isLocked)]) locked = [mgr isLocked];
            if (locked && [mgr respondsToSelector:@selector(unlock)]) [mgr unlock];
            else if (!locked && [mgr respondsToSelector:@selector(lock)]) [mgr lock];
        }
    } @catch (NSException *ex) {}
}

- (void)_takeScreenshot {
    @try {
        id sb = [UIApplication sharedApplication];
        if ([sb respondsToSelector:@selector(takeScreenshot)]) {
            [sb performSelector:@selector(takeScreenshot) withObject:nil afterDelay:0.25];
        }
    } @catch (NSException *ex) {}
}

- (void)_toggleAppShift {
    [[MBMenuBarController sharedController] toggleAppShiftBelowBar];
}

- (void)_toggleAutoHideInApps {
    [[MBMenuBarController sharedController] toggleAutoHideInApps];
}

- (void)_toggleBlockPullDown { [[MBMenuBarController sharedController] toggleBlockTopPullDown]; }
- (void)_toggleBarPosition { [[MBMenuBarController sharedController] toggleBarPosition]; }
- (void)_tempHideBar { [[MBMenuBarController sharedController] temporarilyHideForSeconds:60.0]; }

- (void)_lockScreen {
    @try {
        id sb = [UIApplication sharedApplication];
        if ([sb respondsToSelector:@selector(_simulateLockButtonPress)]) [sb _simulateLockButtonPress];
    } @catch (NSException *ex) {}
}

- (void)_goHome {
    @try {
        id sb = [UIApplication sharedApplication];
        if ([sb respondsToSelector:@selector(_simulateHomeButtonPress)]) [sb _simulateHomeButtonPress];
    } @catch (NSException *ex) {}
}

- (void)_promptRespring {
    [[MBMenuBarController sharedController] showModalTitle:@"重新启动桌面"
                                                   message:@"确定要重新启动 SpringBoard（注销桌面）吗？"
                                              confirmTitle:@"重新启动"
                                                    target:self
                                                    action:@selector(_performRespring)];
}

- (void)_performRespring {
    @try {
        Class fbs = MBClassNamed(@"FBSystemService");
        if (fbs && [fbs respondsToSelector:@selector(sharedInstance)]) {
            id inst = [fbs sharedInstance];
            if ([inst respondsToSelector:@selector(exitAndRelaunch:)]) {
                [inst exitAndRelaunch:YES];
                return;
            }
        }
    } @catch (NSException *ex) {}
}

@end
