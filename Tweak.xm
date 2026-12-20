#import <UIKit/UIKit.h>
#import <CoreFoundation/CoreFoundation.h>
#import <notify.h>
#import "Headers/MBLog.h"
#import "Headers/MBPrivateDecls.h"
#import "Source/MBMenuBarController.h"

@interface SBControlCenterController : NSObject
- (BOOL)isVisible;
@end

@interface SBCoverSheetPresentationManager : NSObject
+ (instancetype)sharedInstance;
- (BOOL)isPresented;
@end

@interface SBCoverSheetSlidingViewController : UIViewController
@end

#pragma mark - SpringBoard Hooks

static int gMBLockToken = 0;

static void MBLockStateCallback(CFNotificationCenterRef center, void *observer, CFStringRef name, const void *object, CFDictionaryRef userInfo) {
    uint64_t state = 0;
    if (gMBLockToken != 0) {
        notify_get_state(gMBLockToken, &state);
    }
    [[MBMenuBarController sharedController] setLockScreenActive:(state != 0)];
}

static BOOL MBShouldBlockTopPullDown(void) {
    MBMenuBarController *ctrl = [MBMenuBarController sharedController];
    return ctrl && [ctrl isBlockingTopPullDown];
}

%group SpringBoardHooks

%hook SpringBoard

- (void)applicationDidFinishLaunching:(id)application {
    %orig;
    MBLog(@"SpringBoard applicationDidFinishLaunching (2.6.3)");
    @try {
        notify_register_check("com.apple.springboard.lockstate", &gMBLockToken);
        CFNotificationCenterAddObserver(
            CFNotificationCenterGetDarwinNotifyCenter(),
            NULL,
            MBLockStateCallback,
            CFSTR("com.apple.springboard.lockstate"),
            NULL,
            CFNotificationSuspensionBehaviorDeliverImmediately
        );
        MBMenuBarController *ctrl = [MBMenuBarController sharedController];
        [ctrl performSelector:@selector(installOnActiveScene) withObject:nil afterDelay:2.5];
    } @catch (NSException *ex) {
        MBLog(@"applicationDidFinishLaunching exception: %@", ex);
    }
}

%end

%hook SBControlCenterController

- (BOOL)allowShowTransition {
    if (MBShouldBlockTopPullDown()) return NO;
    return %orig;
}

- (BOOL)allowShowTransitionSystemGesture {
    if (MBShouldBlockTopPullDown()) return NO;
    return %orig;
}

- (BOOL)gestureRecognizerShouldBegin:(id)gestureRecognizer {
    if (MBShouldBlockTopPullDown()) {
        BOOL visible = ([self respondsToSelector:@selector(isVisible)] && [self isVisible]);
        if (!visible) return NO;
    }
    return %orig;
}

%end

%hook SBCoverSheetSlidingViewController

- (BOOL)gestureRecognizerShouldBegin:(id)gestureRecognizer {
    if (MBShouldBlockTopPullDown()) {
        BOOL presented = NO;
        Class mgrCls = NSClassFromString(@"SBCoverSheetPresentationManager");
        if (mgrCls && [mgrCls respondsToSelector:@selector(sharedInstance)]) {
            SBCoverSheetPresentationManager *mgr = [mgrCls sharedInstance];
            if (mgr && [mgr respondsToSelector:@selector(isPresented)]) {
                presented = [mgr isPresented];
            }
        }
        if (!presented) return NO;
    }
    return %orig;
}

%end

%end // SpringBoardHooks

#pragma mark - App Window Viewport Shift Hooks (macOS-style: app sits below 24pt menu bar, full bottom intact)

static int gMBAppInsetToken = 0;
static CGFloat gMBAppInsetCached = 24.0f;

static CGFloat MBReadCurrentAppTopInset(void) {
    if (gMBAppInsetToken != 0) {
        uint64_t st = 0;
        if (notify_get_state(gMBAppInsetToken, &st) == NOTIFY_STATUS_OK) {
            if (st <= 64) {
                gMBAppInsetCached = (CGFloat)st;
            }
        }
    }
    return gMBAppInsetCached;
}

static CGFloat MBSceneHeightForWindow(UIWindow *win) {
    if (win.windowScene) {
        CGFloat h = win.windowScene.coordinateSpace.bounds.size.height;
        if (h > 100.0f) return h;
    }
    if (win.screen) {
        CGFloat h = win.screen.bounds.size.height;
        if (h > 100.0f) return h;
    }
    return [UIScreen mainScreen].bounds.size.height;
}

static BOOL MBShouldAdjustAppWindow(UIWindow *win) {
    if (!win) return NO;
    if (fabs(win.windowLevel - UIWindowLevelNormal) > 0.5f) return NO;
    NSString *clsName = NSStringFromClass([win class]);
    if (!clsName) return NO;
    if ([clsName containsString:@"Keyboard"] ||
        [clsName containsString:@"TextEffects"] ||
        [clsName containsString:@"StatusBar"] ||
        [clsName containsString:@"Remote"] ||
        [clsName containsString:@"AutoFill"] ||
        [clsName containsString:@"Alert"] ||
        [clsName containsString:@"Overlay"] ||
        [clsName containsString:@"MBMenuBar"]) {
        return NO;
    }
    return YES;
}

@interface MBAppWindowRefresher : NSObject
+ (instancetype)sharedRefresher;
- (void)refreshAllWindowsOnMain;
@end

@implementation MBAppWindowRefresher
+ (instancetype)sharedRefresher {
    static MBAppWindowRefresher *inst = nil;
    if (!inst) inst = [[MBAppWindowRefresher alloc] init];
    return inst;
}
- (void)refreshAllWindowsOnMain {
    if (![NSThread isMainThread]) {
        [self performSelectorOnMainThread:@selector(refreshAllWindowsOnMain) withObject:nil waitUntilDone:NO];
        return;
    }
    @try {
        MBReadCurrentAppTopInset();
        NSSet<UIScene *> *scenes = [UIApplication sharedApplication].connectedScenes;
        for (UIScene *s in scenes) {
            if (![s isKindOfClass:[UIWindowScene class]]) continue;
            UIWindowScene *ws = (UIWindowScene *)s;
            CGFloat sceneH = ws.coordinateSpace.bounds.size.height;
            if (sceneH < 100.0f) continue;
            for (UIWindow *w in ws.windows) {
                if (!MBShouldAdjustAppWindow(w)) continue;
                CGRect f = w.frame;
                // Only adjust full-height app windows (normal or Split View), leave floating/Slide Over untouched
                if (fabs((f.origin.y + f.size.height) - sceneH) <= 2.0f && f.origin.y <= 64.0f) {
                    CGRect resetFrame = CGRectMake(f.origin.x, 0.0f, f.size.width, sceneH);
                    [w setFrame:resetFrame];
                    [w safeAreaInsetsDidChange];
                    [w setNeedsLayout];
                }
            }
        }
    } @catch (NSException *ex) {}
}
@end

static void MBAppInsetChangedCallback(CFNotificationCenterRef center, void *observer, CFStringRef name, const void *object, CFDictionaryRef userInfo) {
    [[MBAppWindowRefresher sharedRefresher] performSelectorOnMainThread:@selector(refreshAllWindowsOnMain) withObject:nil waitUntilDone:NO];
}

%group AppWindowHooks

static void MBApplyWindowShiftIfNeeded(UIWindow *win) {
    if (!MBShouldAdjustAppWindow(win)) return;
    CGFloat inset = MBReadCurrentAppTopInset();
    CGFloat sceneH = MBSceneHeightForWindow(win);
    CGRect f = win.frame;
    if (inset > 0.5f && sceneH > 200.0f &&
        f.origin.y <= 1.0f &&
        fabs(f.size.height - sceneH) <= 2.0f) {
        [win setFrame:f];
    }
}

%hook UIWindow

- (instancetype)initWithWindowScene:(UIWindowScene *)windowScene {
    id res = %orig;
    if (res) {
        MBApplyWindowShiftIfNeeded((UIWindow *)res);
    }
    return res;
}

- (void)setRootViewController:(UIViewController *)rootViewController {
    MBApplyWindowShiftIfNeeded(self);
    %orig;
}

- (void)setFrame:(CGRect)frame {
    if (MBShouldAdjustAppWindow(self)) {
        CGFloat inset = MBReadCurrentAppTopInset();
        CGFloat sceneH = MBSceneHeightForWindow(self);
        if (inset > 0.5f && sceneH > 200.0f &&
            frame.origin.y <= 1.0f &&
            fabs(frame.size.height - sceneH) <= 2.0f) {
            frame.origin.y = inset;
            frame.size.height = sceneH - inset;
            self.clipsToBounds = YES;
        }
    }
    %orig(frame);
}

- (void)makeKeyAndVisible {
    MBApplyWindowShiftIfNeeded(self);
    %orig;
    MBApplyWindowShiftIfNeeded(self);
}

- (void)setHidden:(BOOL)hidden {
    if (!hidden) {
        MBApplyWindowShiftIfNeeded(self);
    }
    %orig;
    if (!hidden) {
        MBApplyWindowShiftIfNeeded(self);
    }
}

- (UIEdgeInsets)safeAreaInsets {
    UIEdgeInsets orig = %orig;
    if (MBShouldAdjustAppWindow(self)) {
        CGFloat inset = MBReadCurrentAppTopInset();
        if (inset > 0.5f && orig.top > 0.0f) {
            orig.top = MAX(0.0f, orig.top - inset);
        }
    }
    return orig;
}

- (UIEdgeInsets)_sceneSafeAreaInsetsIncludingStatusBar:(BOOL)includingStatusBar {
    UIEdgeInsets orig = %orig;
    if (MBShouldAdjustAppWindow(self)) {
        CGFloat inset = MBReadCurrentAppTopInset();
        if (inset > 0.5f && orig.top > 0.0f) {
            orig.top = MAX(0.0f, orig.top - inset);
        }
    }
    return orig;
}

%end

%hook UIApplication

- (CGRect)statusBarFrame {
    if (MBReadCurrentAppTopInset() > 0.5f) {
        return CGRectZero;
    }
    return %orig;
}

- (BOOL)isStatusBarHidden {
    if (MBReadCurrentAppTopInset() > 0.5f) {
        return YES;
    }
    return %orig;
}

%end

%hook UIStatusBarManager

- (CGRect)statusBarFrame {
    if (MBReadCurrentAppTopInset() > 0.5f) {
        return CGRectZero;
    }
    return %orig;
}

- (BOOL)isStatusBarHidden {
    if (MBReadCurrentAppTopInset() > 0.5f) {
        return YES;
    }
    return %orig;
}

%end


%hook UIApplicationSceneSettings

- (UIEdgeInsets)safeAreaInsetsPortrait {
    UIEdgeInsets orig = %orig;
    CGFloat inset = MBReadCurrentAppTopInset();
    if (inset > 0.5f && orig.top > 0.0f) {
        orig.top = MAX(0.0f, orig.top - inset);
    }
    return orig;
}

- (UIEdgeInsets)safeAreaInsetsLandscapeLeft {
    UIEdgeInsets orig = %orig;
    CGFloat inset = MBReadCurrentAppTopInset();
    if (inset > 0.5f && orig.top > 0.0f) {
        orig.top = MAX(0.0f, orig.top - inset);
    }
    return orig;
}

- (UIEdgeInsets)safeAreaInsetsLandscapeRight {
    UIEdgeInsets orig = %orig;
    CGFloat inset = MBReadCurrentAppTopInset();
    if (inset > 0.5f && orig.top > 0.0f) {
        orig.top = MAX(0.0f, orig.top - inset);
    }
    return orig;
}

- (UIEdgeInsets)safeAreaInsetsPortraitUpsideDown {
    UIEdgeInsets orig = %orig;
    CGFloat inset = MBReadCurrentAppTopInset();
    if (inset > 0.5f && orig.top > 0.0f) {
        orig.top = MAX(0.0f, orig.top - inset);
    }
    return orig;
}

%end

%end // AppWindowHooks

%ctor {
    @autoreleasepool {
        NSString *bid = [NSBundle mainBundle].bundleIdentifier ?: @"";
        NSString *execPath = [NSBundle mainBundle].executablePath ?: @"";
        if ([bid isEqualToString:@"com.apple.springboard"]) {
            MBLog(@"=== iPadMenuBar 2.6.3 SpringBoard ctor pid=%d ===", getpid());
            %init(SpringBoardHooks);
        } else {
            if (bid.length == 0 ||
                [execPath containsString:@".appex"] ||
                [execPath containsString:@"/PlugIns/"] ||
                [execPath containsString:@"/XPCServices/"] ||
                [bid hasPrefix:@"com.apple.WebKit"] ||
                [bid isEqualToString:@"com.apple.backboardd"]) {
                return;
            }
            notify_register_check("com.linfunui.ipadmenubar.appinset", &gMBAppInsetToken);
            MBReadCurrentAppTopInset();
            CFNotificationCenterAddObserver(
                CFNotificationCenterGetDarwinNotifyCenter(),
                NULL,
                MBAppInsetChangedCallback,
                CFSTR("com.linfunui.ipadmenubar.appinset"),
                NULL,
                CFNotificationSuspensionBehaviorDeliverImmediately
            );
            %init(AppWindowHooks);
        }
    }
}
