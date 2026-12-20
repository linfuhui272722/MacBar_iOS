#import "MBMenuBarController.h"
#import "AppleBluetoothExtra.h"
#import "MBTheme.h"
#import "MBLog.h"
#import "MBPrivateDecls.h"
#include <dlfcn.h>

@interface MBBluetoothIconView : UIView
@property (nonatomic, assign) BOOL powered;
@property (nonatomic, assign) BOOL hasConnected;
@property (nonatomic, strong) UIColor *strokeColor;
@end

@implementation MBBluetoothIconView

- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx) return;
    UIColor *c = self.strokeColor ?: [UIColor labelColor];
    [c setStroke];
    [c setFill];

    CGFloat cx = CGRectGetMidX(rect);
    CGFloat cy = CGRectGetMidY(rect);
    CGFloat h = 12.0f;
    CGFloat w = 4.5f;

    CGContextSetLineWidth(ctx, 1.35f);
    CGContextSetLineCap(ctx, kCGLineCapRound);
    CGContextSetLineJoin(ctx, kCGLineJoinRound);

    CGContextMoveToPoint(ctx, cx - w, cy - h * 0.25f);
    CGContextAddLineToPoint(ctx, cx + w, cy + h * 0.25f);
    CGContextAddLineToPoint(ctx, cx, cy + h * 0.5f);
    CGContextAddLineToPoint(ctx, cx, cy - h * 0.5f);
    CGContextAddLineToPoint(ctx, cx + w, cy - h * 0.25f);
    CGContextAddLineToPoint(ctx, cx - w, cy + h * 0.25f);
    CGContextStrokePath(ctx);

    if (self.hasConnected && self.powered) {
        CGContextFillEllipseInRect(ctx, CGRectMake(cx - w - 3.5f, cy - 1.3f, 2.6f, 2.6f));
        CGContextFillEllipseInRect(ctx, CGRectMake(cx + w + 0.9f, cy - 1.3f, 2.6f, 2.6f));
    } else if (!self.powered) {
        CGContextSetLineWidth(ctx, 1.3f);
        CGContextMoveToPoint(ctx, cx - 6.5f, cy + 5.5f);
        CGContextAddLineToPoint(ctx, cx + 6.5f, cy - 5.5f);
        CGContextStrokePath(ctx);
    }
}

@end

@interface AppleBluetoothExtra ()
@property (nonatomic, strong) MBBluetoothIconView *iconView;
@property (nonatomic, strong) NSTimer *timer;
@property (nonatomic, assign) BOOL btOn;
@property (nonatomic, assign) BOOL btConnected;
@end

@implementation AppleBluetoothExtra

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:CGRectMake(0, 0, 24.0f, MBMenuBarHeight())])) {
        _iconView = [[MBBluetoothIconView alloc] initWithFrame:CGRectMake(0, 0, 24.0f, MBMenuBarHeight())];
        _iconView.backgroundColor = [UIColor clearColor];
        [self.menuExtraView addSubview:_iconView];
        [self _refresh];
        self.menu = [self _buildMenu];
        _timer = [NSTimer scheduledTimerWithTimeInterval:6.0 target:self selector:@selector(_refresh) userInfo:nil repeats:YES];
    }
    return self;
}

- (void)dealloc { [_timer invalidate]; }

- (BluetoothManager *)_btManager {
    static BOOL loaded = NO;
    if (!loaded) {
        dlopen("/System/Library/PrivateFrameworks/BluetoothManager.framework/BluetoothManager", RTLD_LAZY);
        loaded = YES;
    }
    Class cls = MBClassNamed(@"BluetoothManager");
    if (cls && [cls respondsToSelector:@selector(sharedInstance)]) return [cls sharedInstance];
    return nil;
}

- (void)_refresh {
    if (![NSThread isMainThread]) {
        [self performSelectorOnMainThread:@selector(_refresh) withObject:nil waitUntilDone:NO];
        return;
    }
    @try {
        BluetoothManager *mgr = [self _btManager];
        if (mgr) {
            _btOn = ([mgr respondsToSelector:@selector(powered)] && [mgr powered]) ||
                    ([mgr respondsToSelector:@selector(enabled)] && [mgr enabled]);
            NSArray *conn = [mgr respondsToSelector:@selector(connectedDevices)] ? [mgr connectedDevices] : nil;
            _btConnected = (conn.count > 0);
        }
    } @catch (NSException *ex) {}

    _iconView.powered = _btOn;
    _iconView.hasConnected = _btConnected;
    _iconView.strokeColor = _btOn ? [MBTheme menuBarTextColor] : [MBTheme menuBarSecondaryTextColor];
    [_iconView setNeedsDisplay];
}

- (void)setActiveHighlight:(BOOL)active {
    _iconView.strokeColor = _btOn ? [MBTheme menuBarTextColor] : [MBTheme menuBarSecondaryTextColor];
    [_iconView setNeedsDisplay];
}

- (void)themeDidChange { [self _refresh]; }

- (void)menuWillOpen {
    [self _refresh];
    self.menu = [self _buildMenu];
}

- (NSString *)_symbolForDeviceName:(NSString *)name {
    NSString *low = name.lowercaseString ?: @"";
    if ([low containsString:@"airpods"] || [low containsString:@"buds"] || [low containsString:@"ear"]) return @"airpodspro";
    if ([low containsString:@"headphone"] || [low containsString:@"beats"] || [low containsString:@"sony"] || [low containsString:@"bose"] || [low containsString:@"耳机"]) return @"headphones";
    if ([low containsString:@"keyboard"] || [low containsString:@"键盘"] || [low containsString:@"folio"]) return @"keyboard";
    if ([low containsString:@"mouse"] || [low containsString:@"鼠标"] || [low containsString:@"trackpad"]) return @"computermouse";
    if ([low containsString:@"pencil"] || [low containsString:@"笔"]) return @"applepencil";
    if ([low containsString:@"speaker"] || [low containsString:@"homepod"] || [low containsString:@"音箱"]) return @"hifispeaker.fill";
    if ([low containsString:@"controller"] || [low containsString:@"xbox"] || [low containsString:@"dualsense"] || [low containsString:@"手柄"]) return @"gamecontroller.fill";
    return @"wave.3.right";
}

- (MBMenu *)_buildMenu {
    MBMenu *m = [[MBMenu alloc] initWithTitle:@"蓝牙"];
    m.popoverStyle = YES;

    UIView *hdr = MBBigSurMakeHeaderSwitchRow(@"蓝牙", _btOn, self, @selector(_btSwitchChanged:), nil);
    [m addItem:[MBMenuItem itemWithCustomView:hdr height:36.0f]];

    if (_btOn) {
        @try {
            BluetoothManager *mgr = [self _btManager];
            NSArray<BluetoothDevice *> *paired = [mgr respondsToSelector:@selector(pairedDevices)] ? [mgr pairedDevices] : nil;
            if (paired.count > 0) {
                [m addItem:[MBMenuItem separatorItem]];
                [m addItem:[MBMenuItem headerItemWithTitle:@"设备"]];

                NSInteger limit = MIN((NSInteger)paired.count, 6);
                for (NSInteger i = 0; i < limit; i++) {
                    BluetoothDevice *dev = paired[i];
                    NSString *name = [dev respondsToSelector:@selector(name)] ? ([dev name] ?: @"蓝牙设备") : @"蓝牙设备";
                    BOOL isConn = [dev respondsToSelector:@selector(connected)] ? [dev connected] : NO;
                    UIColor *badgeColor = isConn ? MBBigSurAccentBlue() : [UIColor systemGrayColor];
                    MBMenuItem *di = [m addBadgeItemWithTitle:name
                                                         icon:[self _symbolForDeviceName:name]
                                                   badgeColor:badgeColor
                                                     subtitle:(isConn ? @"已连接" : @"未连接")
                                                       action:@selector(_toggleDevice:)
                                                       target:self];
                    di.representedObject = dev;
                }
            }
        } @catch (NSException *ex) {}
    }

    [m addItem:[MBMenuItem separatorItem]];
    [m addItemWithTitle:@"蓝牙偏好设置…" icon:@"gearshape" action:@selector(_openBTPrefs) target:self];
    return m;
}

- (void)_bgSetBT:(NSNumber *)flag {
    @autoreleasepool {
        @try {
            BluetoothManager *mgr = [self _btManager];
            if (mgr) {
                if ([mgr respondsToSelector:@selector(setPowered:)]) [mgr setPowered:flag.boolValue];
                if ([mgr respondsToSelector:@selector(setEnabled:)]) [mgr setEnabled:flag.boolValue];
            }
        } @catch (NSException *ex) {
            MBLog(@"_bgSetBT exception: %@", ex);
        }
        [self performSelectorOnMainThread:@selector(_refresh) withObject:nil waitUntilDone:NO];
    }
}

- (void)_btSwitchChanged:(UISwitch *)sw {
    _btOn = sw.isOn;
    [NSThread detachNewThreadSelector:@selector(_bgSetBT:) toTarget:self withObject:@(_btOn)];
}

- (void)_bgToggleDevice:(BluetoothDevice *)dev {
    @autoreleasepool {
        @try {
            BluetoothManager *mgr = [self _btManager];
            if (mgr && dev) {
                BOOL isConn = [dev respondsToSelector:@selector(connected)] && [dev connected];
                if (isConn && [mgr respondsToSelector:@selector(disconnectDevice:)]) {
                    [mgr disconnectDevice:dev];
                } else if (!isConn && [mgr respondsToSelector:@selector(connectDevice:)]) {
                    [mgr connectDevice:dev];
                }
            }
        } @catch (NSException *ex) {
            MBLog(@"_bgToggleDevice exception: %@", ex);
        }
        [self performSelectorOnMainThread:@selector(_refresh) withObject:nil waitUntilDone:NO];
    }
}

- (void)_toggleDevice:(MBMenuItem *)item {
    if (item.representedObject) {
        [NSThread detachNewThreadSelector:@selector(_bgToggleDevice:) toTarget:self withObject:item.representedObject];
    }
}

- (void)_openBTPrefs { [[MBMenuBarController sharedController] showSystemPreferencesPane:@"bluetooth"]; }

@end
