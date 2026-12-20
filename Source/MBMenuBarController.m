#import <notify.h>
#import "MBMenuBarController.h"
#import "MBMenuBarView.h"
#import "MBMenuPopupView.h"
#import "MBMenuExtraLoader.h"
#import "MBTheme.h"
#import "MBLog.h"
#import "MBPrivateDecls.h"
#import "MBSystemWindow.h"

@interface MBMenuBarWindow : UIWindow
@property (nonatomic, weak) UIView *barViewRef;
@property (nonatomic, weak) UIView *menuBackdropRef;
@property (nonatomic, weak) UIView *dialogBackdropRef;
@property (nonatomic, weak) UIView *revealStripRef;
@end

@implementation MBMenuBarWindow

- (BOOL)_shouldCreateContextAsSecure { return NO; }
- (BOOL)canBecomeKeyWindow { return NO; }
- (BOOL)_canAffectStatusBarAppearance { return NO; }
- (BOOL)_shouldControlAutorotation { return NO; }

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    if (self.hidden || self.alpha < 0.01f) return nil;
    if (self.dialogBackdropRef && !self.dialogBackdropRef.hidden) {
        UIView *hit = [super hitTest:point withEvent:event];
        return hit ?: self.dialogBackdropRef;
    }
    if (self.menuBackdropRef && !self.menuBackdropRef.hidden) {
        UIView *hit = [super hitTest:point withEvent:event];
        return hit ?: self.menuBackdropRef;
    }
    if (self.barViewRef && !self.barViewRef.hidden && self.barViewRef.userInteractionEnabled && self.barViewRef.alpha > 0.05f) {
        CGPoint p = [self convertPoint:point toView:self.barViewRef];
        if ([self.barViewRef pointInside:p withEvent:event]) {
            return [super hitTest:point withEvent:event];
        }
    }
    if (self.revealStripRef && !self.revealStripRef.hidden && self.revealStripRef.userInteractionEnabled) {
        CGPoint rp = [self convertPoint:point toView:self.revealStripRef];
        if ([self.revealStripRef pointInside:rp withEvent:event]) {
            return self.revealStripRef;
        }
    }
    return nil;
}

@end

static MBMenuBarController *gSharedMBController = nil;

@interface MBMenuBarController () <MBMenuBarViewDelegate, MBMenuPopupViewDelegate, UIGestureRecognizerDelegate>
@property (nonatomic, strong) MBMenuBarWindow *overlayWindow;
@property (nonatomic, strong) MBMenuBarView *barView;
@property (nonatomic, strong) UIButton *menuBackdrop;
@property (nonatomic, strong) MBMenuPopupView *activePopup;
@property (nonatomic, copy, nullable) NSString *activePopupTag;

@property (nonatomic, strong) UIView *dialogBackdrop;
@property (nonatomic, strong) UIView *dialogCard;
@property (nonatomic, weak, nullable) id dialogTarget;
@property (nonatomic, nullable) SEL dialogAction;

@property (nonatomic, strong) NSTimer *frontAppTimer;
@property (nonatomic, assign) NSInteger installRetries;
@property (nonatomic, assign) BOOL lockScreenActive;
@property (nonatomic, assign) BOOL tempHidden;
@property (nonatomic, assign) BOOL belowStatusBar;
@property (nonatomic, assign) BOOL blockTopPullDown;
@property (nonatomic, assign) BOOL autoHideInApps;
@property (nonatomic, assign) BOOL appShiftBelowBar;
@property (nonatomic, assign) int appInsetNotifyToken;
@property (nonatomic, assign) BOOL inForegroundApp;
@property (nonatomic, assign) BOOL barCollapsed;
@property (nonatomic, strong) UIView *topRevealStrip;
@property (nonatomic, assign) CGSize lastLayoutSize;
@property (nonatomic, assign) CGPoint modalDragStartCenter;
@end

@implementation MBMenuBarController

+ (instancetype)sharedController {
    @synchronized(self) {
        if (!gSharedMBController) {
            gSharedMBController = [[MBMenuBarController alloc] init];
        }
    }
    return gSharedMBController;
}

- (instancetype)init {
    if ((self = [super init])) {
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        _belowStatusBar = [ud boolForKey:@"MBBarBelowStatusBar"];
        _blockTopPullDown = ([ud objectForKey:@"MBBlockTopPullDown"] != nil) ? [ud boolForKey:@"MBBlockTopPullDown"] : YES;
        _autoHideInApps = ([ud objectForKey:@"MBAutoHideInApps"] != nil) ? [ud boolForKey:@"MBAutoHideInApps"] : NO;
        _appShiftBelowBar = ([ud objectForKey:@"MBAppShiftBelowBar"] != nil) ? [ud boolForKey:@"MBAppShiftBelowBar"] : YES;
        notify_register_check("com.linfunui.ipadmenubar.appinset", &_appInsetNotifyToken);
        _lastLayoutSize = CGSizeZero;
    }
    return self;
}

- (BOOL)isBelowStatusBar { return _belowStatusBar; }
- (BOOL)isBlockTopPullDownEnabled { return _blockTopPullDown; }

- (BOOL)isBlockingTopPullDown {
    if (!_blockTopPullDown) return NO;
    if (!self.overlayWindow || self.overlayWindow.hidden) return NO;
    if (self.lockScreenActive || self.tempHidden) return NO;
    return YES;
}

- (void)toggleBlockTopPullDown {
    self.blockTopPullDown = !self.blockTopPullDown;
    [[NSUserDefaults standardUserDefaults] setBool:self.blockTopPullDown forKey:@"MBBlockTopPullDown"];
}

- (BOOL)isAutoHideInAppsEnabled { return _autoHideInApps; }

- (void)_broadcastAppTopInset {
    if (self.appInsetNotifyToken == 0) return;
    BOOL active = self.appShiftBelowBar && !self.autoHideInApps && !self.lockScreenActive && !self.tempHidden;
    uint64_t inset = active ? (uint64_t)llround(MBMenuBarHeight() + (self.belowStatusBar ? 24.0f : 0.0f)) : 0;
    notify_set_state(self.appInsetNotifyToken, inset);
    notify_post("com.linfunui.ipadmenubar.appinset");
}

- (BOOL)isAppShiftBelowBarEnabled { return _appShiftBelowBar; }

- (void)toggleAppShiftBelowBar {
    self.appShiftBelowBar = !self.appShiftBelowBar;
    [[NSUserDefaults standardUserDefaults] setBool:self.appShiftBelowBar forKey:@"MBAppShiftBelowBar"];
    [self _broadcastAppTopInset];
}

- (void)toggleAutoHideInApps {
    self.autoHideInApps = !self.autoHideInApps;
    [[NSUserDefaults standardUserDefaults] setBool:self.autoHideInApps forKey:@"MBAutoHideInApps"];
    if (!self.autoHideInApps) {
        [self _setBarCollapsed:NO animated:YES];
    } else if (self.inForegroundApp && !self.activePopup && !self.dialogCard) {
        [self _setBarCollapsed:YES animated:YES];
    }
    [self _broadcastAppTopInset];
}

- (UIWindowScene *)findActiveWindowScene {
    NSSet<UIScene *> *scenes = [UIApplication sharedApplication].connectedScenes;
    UIWindowScene *fallback = nil;
    UIScreen *mainScreen = [UIScreen mainScreen];
    for (UIScene *s in scenes) {
        if (![s isKindOfClass:[UIWindowScene class]]) continue;
        UIWindowScene *ws = (UIWindowScene *)s;
        if (ws.screen == mainScreen && ws.activationState == UISceneActivationStateForegroundActive) {
            return ws;
        }
        if (ws.screen == mainScreen && !fallback) {
            fallback = ws;
        }
    }
    return fallback;
}

- (void)installOnActiveScene {
    if (![NSThread isMainThread]) {
        [self performSelectorOnMainThread:@selector(installOnActiveScene) withObject:nil waitUntilDone:NO];
        return;
    }
    @try {
        if (self.overlayWindow) {
            [self updateVisibility];
            return;
        }
        UIWindowScene *scene = [self findActiveWindowScene];
        if (!scene) {
            if (self.installRetries < 10) {
                self.installRetries++;
                [self performSelector:@selector(installOnActiveScene) withObject:nil afterDelay:1.5];
            }
            return;
        }

        self.overlayWindow = [[MBMenuBarWindow alloc] initWithWindowScene:scene];
        self.overlayWindow.frame = scene.coordinateSpace.bounds;
        self.overlayWindow.windowLevel = UIWindowLevelStatusBar + 150.0f;
        self.overlayWindow.backgroundColor = [UIColor clearColor];
        self.overlayWindow.opaque = NO;
        self.overlayWindow.rootViewController = self;
        self.overlayWindow.hidden = NO;

        [self setupSubviewsIfNeeded];
        [[MBMenuExtraLoader sharedLoader] loadAutoloadedExtras];
        [self.barView reloadStatusItems];
        [self refreshFrontmostApplication];

        if (!self.frontAppTimer) {
            self.frontAppTimer = [NSTimer scheduledTimerWithTimeInterval:0.6
                                                                  target:self
                                                                selector:@selector(refreshFrontmostApplication)
                                                                userInfo:nil
                                                                 repeats:YES];
        }
        [self updateVisibility];
        MBLog(@"MacBar 2.6.3 Big Sur Native Windows installed OK");
    } @catch (NSException *ex) {
        MBLog(@"installOnActiveScene exception: %@", ex);
    }
}

- (void)setupSubviewsIfNeeded {
    if (self.barView) return;
    self.view.backgroundColor = [UIColor clearColor];
    self.lastLayoutSize = self.view.bounds.size;

    self.menuBackdrop = [UIButton buttonWithType:UIButtonTypeCustom];
    self.menuBackdrop.frame = self.view.bounds;
    self.menuBackdrop.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.menuBackdrop.backgroundColor = [UIColor colorWithWhite:0.0f alpha:0.01f];
    self.menuBackdrop.hidden = YES;
    [self.menuBackdrop addTarget:self action:@selector(dismissActiveMenu) forControlEvents:UIControlEventTouchDown];
    [self.view addSubview:self.menuBackdrop];

    CGFloat y = self.belowStatusBar ? 24.0f : 0.0f;
    self.topRevealStrip = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.view.bounds.size.width, 10.0f)];
    self.topRevealStrip.backgroundColor = [UIColor colorWithWhite:0.0f alpha:0.01f];
    self.topRevealStrip.hidden = YES;
    UIPanGestureRecognizer *revealPan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(_handleRevealStripPan:)];
    [self.topRevealStrip addGestureRecognizer:revealPan];
    [self.view addSubview:self.topRevealStrip];

    self.barView = [[MBMenuBarView alloc] initWithFrame:CGRectMake(0, y, self.view.bounds.size.width, MBMenuBarHeight())];
    self.barView.delegate = self;
    UIPanGestureRecognizer *hideBarPan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(_handleBarSwipeUp:)];
    [self.barView addGestureRecognizer:hideBarPan];
    [self.view addSubview:self.barView];

    self.dialogBackdrop = [[UIView alloc] initWithFrame:self.view.bounds];
    self.dialogBackdrop.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.dialogBackdrop.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.10f];
    self.dialogBackdrop.hidden = YES;
    [self.view addSubview:self.dialogBackdrop];

    self.overlayWindow.barViewRef = self.barView;
    self.overlayWindow.menuBackdropRef = self.menuBackdrop;
    self.overlayWindow.dialogBackdropRef = self.dialogBackdrop;
    self.overlayWindow.revealStripRef = self.topRevealStrip;
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGSize curSize = self.view.bounds.size;
    CGFloat w = curSize.width;
    CGFloat y = self.belowStatusBar ? 24.0f : 0.0f;
    if (self.topRevealStrip) {
        self.topRevealStrip.frame = CGRectMake(0, 0, w, 10.0f);
    }
    if (self.barView) {
        CGAffineTransform savedT = self.barView.transform;
        self.barView.transform = CGAffineTransformIdentity;
        self.barView.frame = CGRectMake(0, y, w, MBMenuBarHeight());
        self.barView.transform = savedT;
    }
    if (self.menuBackdrop) {
        self.menuBackdrop.frame = self.view.bounds;
    }
    if (self.dialogBackdrop) {
        self.dialogBackdrop.frame = self.view.bounds;
    }
    if (!CGSizeEqualToSize(self.lastLayoutSize, curSize)) {
        self.lastLayoutSize = curSize;
        if (self.activePopup) {
            [self _dismissActiveMenuImmediate];
        }
        if (self.dialogCard && !self.dialogBackdrop.hidden) {
            [self _clampDialogCardToBounds];
        }
    }
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection {
    [super traitCollectionDidChange:previousTraitCollection];
    [MBTheme menuBarThemeDidChange];
    [self.barView applyTheme];
}

- (void)setLockScreenActive:(BOOL)locked {
    _lockScreenActive = locked;
    if (![NSThread isMainThread]) {
        [self performSelectorOnMainThread:@selector(updateVisibility) withObject:nil waitUntilDone:NO];
        return;
    }
    [self updateVisibility];
}

- (void)updateVisibility {
    BOOL shouldHide = self.lockScreenActive || self.tempHidden;
    if (shouldHide) {
        [self _dismissActiveMenuImmediate];
    }
    if (self.overlayWindow) {
        self.overlayWindow.hidden = shouldHide;
    }
    [self _broadcastAppTopInset];
}

- (void)toggleBarPosition {
    self.belowStatusBar = !self.belowStatusBar;
    [[NSUserDefaults standardUserDefaults] setBool:self.belowStatusBar forKey:@"MBBarBelowStatusBar"];
    [self _dismissActiveMenuImmediate];
    CGFloat w = self.view.bounds.size.width;
    CGFloat y = self.belowStatusBar ? 24.0f : 0.0f;
    if (self.barView) {
        self.barView.frame = CGRectMake(0, y, w, MBMenuBarHeight());
    }
    [self _broadcastAppTopInset];
}

- (void)temporarilyHideForSeconds:(NSTimeInterval)seconds {
    self.tempHidden = YES;
    [self updateVisibility];
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(_unhideTemp) object:nil];
    [self performSelector:@selector(_unhideTemp) withObject:nil afterDelay:seconds];
}

- (void)_unhideTemp {
    self.tempHidden = NO;
    [self updateVisibility];
}

- (void)refreshFrontmostApplication {
    if (![NSThread isMainThread]) {
        [self performSelectorOnMainThread:@selector(refreshFrontmostApplication) withObject:nil waitUntilDone:NO];
        return;
    }
    if (!self.barView) return;
    @try {
        id sb = [UIApplication sharedApplication];
        SBApplication *frontApp = nil;
        if ([sb respondsToSelector:@selector(_accessibilityFrontMostApplication)]) {
            frontApp = [sb _accessibilityFrontMostApplication];
        }
        NSString *bid = nil;
        NSString *name = nil;
        if (frontApp) {
            if ([frontApp respondsToSelector:@selector(bundleIdentifier)]) bid = [frontApp bundleIdentifier];
            if ([frontApp respondsToSelector:@selector(displayName)]) name = [frontApp displayName];
        }
        if (bid.length == 0) {
            bid = @"com.apple.springboard";
            name = @"访达";
        } else if (name.length == 0) {
            name = bid.pathExtension.length > 0 ? bid.pathExtension : bid;
        }
        [self.barView updateFrontmostApplication:bid displayName:name];
        BOOL nowInApp = ![bid isEqualToString:@"com.apple.springboard"];
        if (nowInApp != self.inForegroundApp) {
            self.inForegroundApp = nowInApp;
            if (self.autoHideInApps) {
                if (nowInApp) {
                    if (!self.activePopup && !self.dialogCard) {
                        [self _setBarCollapsed:YES animated:YES];
                    }
                } else {
                    [self _setBarCollapsed:NO animated:YES];
                }
            }
        }
    } @catch (NSException *ex) {}
}

#pragma mark - macOS Auto-Hide Menu Bar in Apps

- (void)_setBarCollapsed:(BOOL)collapsed animated:(BOOL)animated {
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(_autoRehideBarInApp) object:nil];
    self.barCollapsed = collapsed;
    self.topRevealStrip.hidden = !collapsed;
    if (collapsed) {
        [self.view bringSubviewToFront:self.topRevealStrip];
    }
    CGFloat barOffset = self.belowStatusBar ? 24.0f : 0.0f;
    CGAffineTransform targetT = collapsed
        ? CGAffineTransformMakeTranslation(0, -(MBMenuBarHeight() + barOffset + 4.0f))
        : CGAffineTransformIdentity;
    CGFloat targetAlpha = collapsed ? 0.0f : 1.0f;
    self.barView.userInteractionEnabled = !collapsed;

    if (animated) {
        [UIView beginAnimations:@"MBBarAutoHide" context:NULL];
        [UIView setAnimationDuration:0.22];
        [UIView setAnimationCurve:UIViewAnimationCurveEaseInOut];
        self.barView.transform = targetT;
        self.barView.alpha = targetAlpha;
        [UIView commitAnimations];
    } else {
        self.barView.transform = targetT;
        self.barView.alpha = targetAlpha;
    }
}

- (void)_scheduleAutoRehideIfNeeded:(NSTimeInterval)delay {
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(_autoRehideBarInApp) object:nil];
    if (self.autoHideInApps && self.inForegroundApp && !self.barCollapsed && !self.activePopup && !self.dialogCard) {
        [self performSelector:@selector(_autoRehideBarInApp) withObject:nil afterDelay:delay];
    }
}

- (void)_autoRehideBarInApp {
    if (self.autoHideInApps && self.inForegroundApp && !self.activePopup && !self.dialogCard) {
        [self _setBarCollapsed:YES animated:YES];
    }
}

- (void)_handleRevealStripPan:(UIPanGestureRecognizer *)pan {
    if (!self.barCollapsed) return;
    CGPoint tr = [pan translationInView:self.view];
    if ((pan.state == UIGestureRecognizerStateChanged || pan.state == UIGestureRecognizerStateEnded) && tr.y > 10.0f) {
        [self _setBarCollapsed:NO animated:YES];
        [self _scheduleAutoRehideIfNeeded:4.5];
    }
}

- (void)_handleBarSwipeUp:(UIPanGestureRecognizer *)pan {
    if (self.barCollapsed || !self.inForegroundApp || self.activePopup || self.dialogCard) return;
    CGPoint tr = [pan translationInView:self.view];
    if ((pan.state == UIGestureRecognizerStateChanged || pan.state == UIGestureRecognizerStateEnded) && tr.y < -8.0f) {
        [self _setBarCollapsed:YES animated:YES];
    }
}

#pragma mark - Dropdown Menu Presentation (Flush to Bar, Natural El Capitan Fade)

- (void)menuBarView:(id)barView didRequestMenu:(MBMenu *)menu fromSourceRect:(CGRect)rect tag:(NSString *)tag {
    if (self.activePopup && [self.activePopupTag isEqualToString:tag]) {
        [self dismissActiveMenu];
        return;
    }
    BOOL wasSwitching = (self.activePopup != nil);
    [self _dismissActiveMenuImmediate];
    if (!menu || menu.numberOfItems == 0) return;

    self.menuBackdrop.frame = self.view.bounds;
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(_autoRehideBarInApp) object:nil];
    if (self.barCollapsed) [self _setBarCollapsed:NO animated:NO];
    self.menuBackdrop.hidden = NO;
    [self.view bringSubviewToFront:self.menuBackdrop];
    [self.view bringSubviewToFront:self.barView];

    MBMenuPopupView *popup = [[MBMenuPopupView alloc] initWithMenu:menu];
    popup.delegate = self;
    CGSize sz = [popup preferredSizeForMaxWidth:self.view.bounds.size.width - 16.0f];
    CGRect rectInSelf = [self.barView convertRect:rect toView:self.view];

    CGFloat x = rectInSelf.origin.x;
    if (x + sz.width > self.view.bounds.size.width - 6.0f) {
        x = self.view.bounds.size.width - sz.width - 6.0f;
    }
    if (x < 6.0f) x = 6.0f;
    // Authentic macOS Big Sur floating dropdown (4pt below menu bar)
    CGFloat y = CGRectGetMaxY(self.barView.frame) + 4.0f;

    popup.frame = CGRectMake(x, y, sz.width, sz.height);
    [self.view insertSubview:popup belowSubview:self.barView];
    self.activePopup = popup;
    self.activePopupTag = tag;
    [self.barView setActiveMenuTag:tag];

    if (!wasSwitching) {
        [popup presentAnimated];
    }
}

- (void)menuPopupDidRequestDismiss:(MBMenuPopupView *)popup {
    [self dismissActiveMenu];
}

- (void)_dismissActiveMenuImmediate {
    if (self.activePopup) {
        [self.activePopup removeFromSuperview];
        self.activePopup = nil;
    }
    self.activePopupTag = nil;
    self.menuBackdrop.hidden = YES;
    [self.barView setActiveMenuTag:nil];
}

- (void)dismissActiveMenu {
    if (self.activePopup) {
        MBMenuPopupView *closing = self.activePopup;
        self.activePopup = nil;
        [closing dismissAnimated];
    }
    self.activePopupTag = nil;
    self.menuBackdrop.hidden = YES;
    [self.barView setActiveMenuTag:nil];
    [self _scheduleAutoRehideIfNeeded:2.8];
}

#pragma mark - Authentic OS X El Capitan Window Modal (Traffic Lights + Aqua Blue Button)

- (void)showModalTitle:(NSString *)title
               message:(NSString *)message
          confirmTitle:(NSString *)confirmTitle
                target:(id)target
                action:(SEL)action {
    [self _dismissActiveMenuImmediate];
    [self dismissModal];

    self.dialogTarget = target;
    self.dialogAction = action;
    self.dialogBackdrop.frame = self.view.bounds;
    self.dialogBackdrop.hidden = NO;
    [self.view bringSubviewToFront:self.dialogBackdrop];

    BOOL dark = [MBTheme isDark];
    CGFloat cardW = 356.0f;
    UIBlurEffect *blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterial];
    UIVisualEffectView *card = [[UIVisualEffectView alloc] initWithEffect:blur];
    card.layer.cornerRadius = 12.0f;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.layer.masksToBounds = YES;
    card.layer.borderWidth = 0.5f;
    card.layer.borderColor = dark
        ? [[UIColor whiteColor] colorWithAlphaComponent:0.18f].CGColor
        : [[UIColor blackColor] colorWithAlphaComponent:0.22f].CGColor;

    // El Capitan Window Titlebar (24pt)
    UIView *titleBar = [[UIView alloc] initWithFrame:CGRectMake(0, 0, cardW, 26.0f)];
    titleBar.backgroundColor = dark
        ? [UIColor colorWithWhite:0.20f alpha:0.65f]
        : [UIColor colorWithWhite:0.92f alpha:0.75f];
    [card.contentView addSubview:titleBar];

    UIPanGestureRecognizer *modalPan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(_handleModalTitlePan:)];
    modalPan.delegate = self;
    modalPan.cancelsTouchesInView = YES;
    [titleBar addGestureRecognizer:modalPan];

    UIView *tbLine = [[UIView alloc] initWithFrame:CGRectMake(0, 25.5f, cardW, 0.5f)];
    tbLine.backgroundColor = dark
        ? [[UIColor whiteColor] colorWithAlphaComponent:0.12f]
        : [[UIColor blackColor] colorWithAlphaComponent:0.14f];
    [titleBar addSubview:tbLine];

    // Iconic macOS Traffic Lights (Red closes window)
    UIButton *redDot = [UIButton buttonWithType:UIButtonTypeCustom];
    redDot.frame = CGRectMake(9.0f, 7.0f, 12.0f, 12.0f);
    redDot.backgroundColor = [UIColor colorWithRed:1.0f green:0.37f blue:0.34f alpha:1.0f];
    redDot.layer.cornerRadius = 6.0f;
    [redDot addTarget:self action:@selector(dismissModal) forControlEvents:UIControlEventTouchUpInside];
    [titleBar addSubview:redDot];

    UIView *yellowDot = [[UIView alloc] initWithFrame:CGRectMake(29.0f, 7.0f, 12.0f, 12.0f)];
    yellowDot.backgroundColor = [UIColor colorWithRed:1.0f green:0.74f blue:0.18f alpha:1.0f];
    yellowDot.layer.cornerRadius = 6.0f;
    [titleBar addSubview:yellowDot];

    UIView *greenDot = [[UIView alloc] initWithFrame:CGRectMake(49.0f, 7.0f, 12.0f, 12.0f)];
    greenDot.backgroundColor = [UIColor colorWithRed:0.15f green:0.79f blue:0.25f alpha:1.0f];
    greenDot.layer.cornerRadius = 6.0f;
    [titleBar addSubview:greenDot];

    UILabel *titleLbl = [[UILabel alloc] initWithFrame:CGRectMake(72.0f, 0, cardW - 144.0f, 26.0f)];
    titleLbl.text = title;
    titleLbl.font = [UIFont systemFontOfSize:13.0f weight:UIFontWeightMedium];
    titleLbl.textColor = [MBTheme menuBarTextColor];
    titleLbl.textAlignment = NSTextAlignmentCenter;
    [titleBar addSubview:titleLbl];

    UILabel *msgLbl = [[UILabel alloc] initWithFrame:CGRectMake(22.0f, 40.0f, cardW - 44.0f, 100.0f)];
    msgLbl.text = message;
    msgLbl.font = [UIFont systemFontOfSize:13.0f];
    msgLbl.textColor = [MBTheme menuBarTextColor];
    msgLbl.textAlignment = NSTextAlignmentLeft;
    msgLbl.numberOfLines = 0;
    CGSize msgSz = [msgLbl sizeThatFits:CGSizeMake(cardW - 44.0f, 280.0f)];
    msgLbl.frame = CGRectMake(22.0f, 40.0f, cardW - 44.0f, MAX(36.0f, msgSz.height + 6.0f));
    [card.contentView addSubview:msgLbl];

    CGFloat btnY = CGRectGetMaxY(msgLbl.frame) + 18.0f;
    CGFloat btnH = 26.0f;
    if (confirmTitle.length > 0) {
        UIButton *okBtn = [UIButton buttonWithType:UIButtonTypeCustom];
        okBtn.frame = CGRectMake(cardW - 108.0f, btnY, 88.0f, btnH);
        okBtn.backgroundColor = MBElCapitanBlueColor();
        okBtn.layer.cornerRadius = 6.0f;
        [okBtn setTitle:confirmTitle forState:UIControlStateNormal];
        [okBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        okBtn.titleLabel.font = [UIFont systemFontOfSize:13.0f weight:UIFontWeightMedium];
        [okBtn addTarget:self action:@selector(_confirmModal) forControlEvents:UIControlEventTouchUpInside];
        [card.contentView addSubview:okBtn];

        UIButton *cancelBtn = [UIButton buttonWithType:UIButtonTypeCustom];
        cancelBtn.frame = CGRectMake(cardW - 204.0f, btnY, 86.0f, btnH);
        cancelBtn.backgroundColor = dark
            ? [UIColor colorWithWhite:0.30f alpha:0.9f]
            : [UIColor colorWithWhite:1.0f alpha:0.9f];
        cancelBtn.layer.cornerRadius = 6.0f;
        cancelBtn.layer.borderWidth = 0.5f;
        cancelBtn.layer.borderColor = [UIColor separatorColor].CGColor;
        [cancelBtn setTitle:@"取消" forState:UIControlStateNormal];
        [cancelBtn setTitleColor:[MBTheme menuBarTextColor] forState:UIControlStateNormal];
        cancelBtn.titleLabel.font = [UIFont systemFontOfSize:13.0f weight:UIFontWeightRegular];
        [cancelBtn addTarget:self action:@selector(dismissModal) forControlEvents:UIControlEventTouchUpInside];
        [card.contentView addSubview:cancelBtn];
    } else {
        UIButton *okBtn = [UIButton buttonWithType:UIButtonTypeCustom];
        okBtn.frame = CGRectMake(cardW - 100.0f, btnY, 80.0f, btnH);
        okBtn.backgroundColor = MBElCapitanBlueColor();
        okBtn.layer.cornerRadius = 6.0f;
        [okBtn setTitle:@"好" forState:UIControlStateNormal];
        [okBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        okBtn.titleLabel.font = [UIFont systemFontOfSize:13.0f weight:UIFontWeightMedium];
        [okBtn addTarget:self action:@selector(dismissModal) forControlEvents:UIControlEventTouchUpInside];
        [card.contentView addSubview:okBtn];
    }

    card.frame = CGRectMake(0, 0, cardW, btnY + btnH + 16.0f);
    card.center = CGPointMake(self.view.bounds.size.width * 0.5f, self.view.bounds.size.height * 0.5f);

    // Subtle El Capitan window fade-in
    card.alpha = 0.0f;
    card.transform = CGAffineTransformMakeScale(0.96f, 0.96f);
    [self.dialogBackdrop addSubview:card];
    self.dialogCard = card;

    [UIView beginAnimations:@"MBModalOpen" context:NULL];
    [UIView setAnimationDuration:0.15];
    [UIView setAnimationCurve:UIViewAnimationCurveEaseOut];
    card.alpha = 1.0f;
    card.transform = CGAffineTransformIdentity;
    [UIView commitAnimations];
}

- (void)_confirmModal {
    id t = self.dialogTarget;
    SEL a = self.dialogAction;
    [self dismissModal];
    if (t && a && [t respondsToSelector:a]) {
        [t performSelector:a withObject:nil afterDelay:0.02];
    }
}

- (void)dismissModal {
    if (self.dialogCard) {
        [self.dialogCard removeFromSuperview];
        self.dialogCard = nil;
    }
    self.dialogTarget = nil;
    self.dialogAction = nil;
    self.dialogBackdrop.hidden = YES;
    [self _scheduleAutoRehideIfNeeded:2.5];
}


- (void)_presentMacWindow:(UIView *)win {
    [self _dismissActiveMenuImmediate];
    [self dismissModal];
    self.dialogBackdrop.frame = self.view.bounds;
    self.dialogBackdrop.hidden = NO;
    [self.view bringSubviewToFront:self.dialogBackdrop];

    win.center = CGPointMake(self.view.bounds.size.width * 0.5f, self.view.bounds.size.height * 0.5f);
    win.alpha = 0.0f;
    win.transform = CGAffineTransformMakeScale(0.96f, 0.96f);
    [self.dialogBackdrop addSubview:win];
    self.dialogCard = win;

    [UIView beginAnimations:@"MBModalOpen" context:NULL];
    [UIView setAnimationDuration:0.16];
    [UIView setAnimationCurve:UIViewAnimationCurveEaseOut];
    win.alpha = 1.0f;
    win.transform = CGAffineTransformIdentity;
    [UIView commitAnimations];
}

- (void)showAboutThisDevice {
    MBSystemWindow *win = [MBSystemWindow aboutWindowWithCloseTarget:self action:@selector(dismissModal)];
    [self _presentMacWindow:win];
}

- (void)_clampDialogCardToBounds {
    if (!self.dialogCard || !self.dialogBackdrop) return;
    CGFloat halfW = self.dialogCard.bounds.size.width * 0.5f;
    CGFloat halfH = self.dialogCard.bounds.size.height * 0.5f;
    CGFloat supW = self.dialogBackdrop.bounds.size.width;
    CGFloat supH = self.dialogBackdrop.bounds.size.height;
    CGFloat minTop = MBMenuBarHeight() + (self.belowStatusBar ? 24.0f : 0.0f) + 2.0f;
    CGFloat maxTop = MAX(minTop, supH - 44.0f);
    CGPoint c = self.dialogCard.center;
    if (c.x < 80.0f - halfW) c.x = 80.0f - halfW;
    if (c.x > supW - 80.0f + halfW) c.x = supW - 80.0f + halfW;
    if (c.y < minTop + halfH) c.y = minTop + halfH;
    if (c.y > maxTop + halfH) c.y = maxTop + halfH;
    self.dialogCard.center = c;
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldReceiveTouch:(UITouch *)touch {
    UIView *v = touch.view;
    while (v && v != gestureRecognizer.view) {
        if ([v isKindOfClass:[UIControl class]]) return NO;
        v = v.superview;
    }
    return YES;
}

- (void)_handleModalTitlePan:(UIPanGestureRecognizer *)pan {
    if (!self.dialogCard || !self.dialogBackdrop) return;
    if (pan.state == UIGestureRecognizerStateBegan) {
        self.modalDragStartCenter = self.dialogCard.center;
    } else if (pan.state == UIGestureRecognizerStateChanged || pan.state == UIGestureRecognizerStateEnded) {
        CGPoint tr = [pan translationInView:self.dialogBackdrop];
        self.dialogCard.center = CGPointMake(self.modalDragStartCenter.x + tr.x, self.modalDragStartCenter.y + tr.y);
        [self _clampDialogCardToBounds];
    }
}

- (void)showSystemPreferencesPane:(NSString *)pane {
    MBSystemWindow *win = [MBSystemWindow preferencesWindowWithInitialPane:pane closeTarget:self action:@selector(dismissModal)];
    [self _presentMacWindow:win];
}

@end
