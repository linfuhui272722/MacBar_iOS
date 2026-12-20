#import "MBCore.h"
#import "MBLog.h"
#import "MBTheme.h"
#import "MBPrivateDecls.h"
#import <objc/runtime.h>
#include <stdio.h>
#include <stdarg.h>
#include <time.h>
#include <sys/stat.h>
#include <dlfcn.h>
#include <ifaddrs.h>
#include <arpa/inet.h>
#include <net/if.h>
#include <string.h>

const CGFloat MBVariableStatusItemLength = -1.0f;

static NSBundle *gMBResourceBundle = nil;

@interface MBBackgroundRunner : NSObject
+ (void)bgOpenURL:(NSString *)urlString;
+ (void)bgOpenBundleID:(NSString *)bundleID;
+ (void)bgSetLowPower:(NSNumber *)flag;
+ (void)bgSetAirplane:(NSNumber *)flag;
+ (void)bgSetDarkMode:(NSNumber *)flag;
@end

@implementation MBBackgroundRunner

+ (void)bgOpenURL:(NSString *)urlString {
    @autoreleasepool {
        if (urlString.length == 0) return;
        NSURL *url = [NSURL URLWithString:urlString];
        if (!url) return;
        @try {
            Class wsCls = MBClassNamed(@"LSApplicationWorkspace");
            if (wsCls && [wsCls respondsToSelector:@selector(defaultWorkspace)]) {
                id ws = [wsCls defaultWorkspace];
                if ([ws respondsToSelector:@selector(openSensitiveURL:withOptions:)]) {
                    if ([ws openSensitiveURL:url withOptions:nil]) return;
                }
                if ([ws respondsToSelector:@selector(openURL:withOptions:)]) {
                    if ([ws openURL:url withOptions:nil]) return;
                }
            }
        } @catch (NSException *ex) {
            MBLog(@"bgOpenURL(%@) exception: %@", urlString, ex);
        }
    }
}

+ (void)bgOpenBundleID:(NSString *)bundleID {
    @autoreleasepool {
        if (bundleID.length == 0) return;
        @try {
            Class wsCls = MBClassNamed(@"LSApplicationWorkspace");
            if (wsCls && [wsCls respondsToSelector:@selector(defaultWorkspace)]) {
                id ws = [wsCls defaultWorkspace];
                if ([ws respondsToSelector:@selector(openApplicationWithBundleID:)]) {
                    [ws openApplicationWithBundleID:bundleID];
                }
            }
        } @catch (NSException *ex) {
            MBLog(@"bgOpenBundleID(%@) exception: %@", bundleID, ex);
        }
    }
}

+ (void)bgSetLowPower:(NSNumber *)flag {
    @autoreleasepool {
        @try {
            dlopen("/System/Library/PrivateFrameworks/CoreDuet.framework/CoreDuet", RTLD_LAZY);
            Class cls = MBClassNamed(@"_CDBatterySaver");
            if (cls && [cls respondsToSelector:@selector(batterySaver)]) {
                id saver = [cls batterySaver];
                if (saver && [saver respondsToSelector:@selector(setPowerMode:error:)]) {
                    NSError *err = nil;
                    [saver setPowerMode:(flag.boolValue ? 1 : 0) error:&err];
                }
            }
        } @catch (NSException *ex) {
            MBLog(@"bgSetLowPower exception: %@", ex);
        }
    }
}

+ (void)bgSetAirplane:(NSNumber *)flag {
    @autoreleasepool {
        @try {
            dlopen("/System/Library/PrivateFrameworks/AppSupport.framework/AppSupport", RTLD_LAZY);
            Class cls = MBClassNamed(@"RadiosPreferences");
            if (cls) {
                id prefs = [[cls alloc] init];
                if (prefs && [prefs respondsToSelector:@selector(setAirplaneMode:)]) {
                    [prefs setAirplaneMode:flag.boolValue];
                }
            }
        } @catch (NSException *ex) {
            MBLog(@"bgSetAirplane exception: %@", ex);
        }
    }
}

+ (void)bgSetDarkMode:(NSNumber *)flag {
    @autoreleasepool {
        @try {
            dlopen("/System/Library/PrivateFrameworks/UIKitServices.framework/UIKitServices", RTLD_LAZY);
            Class cls = MBClassNamed(@"UISUserInterfaceStyleMode");
            if (cls) {
                id mode = [[cls alloc] init];
                if (mode && [mode respondsToSelector:@selector(setModeValue:)]) {
                    [mode setModeValue:(flag.boolValue ? 2 : 1)];
                }
            }
        } @catch (NSException *ex) {
            MBLog(@"bgSetDarkMode exception: %@", ex);
        }
    }
}

@end

Class MBClassNamed(NSString *name) {
    if (name.length == 0) return Nil;
    return objc_getClass(name.UTF8String);
}

void MBLog(NSString *fmt, ...) {
    if (!fmt) return;
    va_list args;
    va_start(args, fmt);
    NSString *msg = [[NSString alloc] initWithFormat:fmt arguments:args];
    va_end(args);

    const char *paths[2] = {
        "/var/mobile/Library/Caches/MacBar.log",
        "/tmp/MacBar.log"
    };

    time_t now = time(NULL);
    struct tm tmNow;
    localtime_r(&now, &tmNow);
    char ts[32];
    strftime(ts, sizeof(ts), "%Y-%m-%d %H:%M:%S", &tmNow);

    const char *cmsg = [msg UTF8String] ?: "";
    for (int i = 0; i < 2; i++) {
        struct stat st;
        const char *mode = "a";
        if (stat(paths[i], &st) == 0 && st.st_size > 256 * 1024) {
            mode = "w";
        }
        FILE *fp = fopen(paths[i], mode);
        if (fp) {
            fprintf(fp, "[%s] %s\n", ts, cmsg);
            fflush(fp);
            fclose(fp);
            break;
        }
    }
}

NSString *MBLocalizedString(NSString *key) {
    if (!key) return @"";
    if (!gMBResourceBundle) {
        NSArray *paths = @[
            @"/var/jb/Library/Application Support/iPadMenuBar/MacBar.bundle",
            @"/var/jb/usr/lib/TweakInject/MacBar.bundle",
            @"/Library/MobileSubstrate/DynamicLibraries/MacBar.bundle"
        ];
        for (NSString *p in paths) {
            NSBundle *b = [NSBundle bundleWithPath:p];
            if (b) {
                gMBResourceBundle = b;
                break;
            }
        }
    }
    if (gMBResourceBundle) {
        NSString *val = [gMBResourceBundle localizedStringForKey:key value:key table:nil];
        if (val.length > 0) return val;
    }
    return key;
}

void MBOpenSystemURL(NSString *urlString) {
    if (urlString.length == 0) return;
    [NSThread detachNewThreadSelector:@selector(bgOpenURL:)
                             toTarget:[MBBackgroundRunner class]
                           withObject:[urlString copy]];
}

void MBOpenApplication(NSString *bundleID) {
    if (bundleID.length == 0) return;
    [NSThread detachNewThreadSelector:@selector(bgOpenBundleID:)
                             toTarget:[MBBackgroundRunner class]
                           withObject:[bundleID copy]];
}

BOOL MBIsDarkModeEnabled(void) {
    @try {
        dlopen("/System/Library/PrivateFrameworks/UIKitServices.framework/UIKitServices", RTLD_LAZY);
        Class cls = MBClassNamed(@"UISUserInterfaceStyleMode");
        if (cls) {
            id mode = [[cls alloc] init];
            if (mode && [mode respondsToSelector:@selector(modeValue)]) {
                return ([mode modeValue] == 2);
            }
        }
    } @catch (NSException *ex) {}
    return [UIScreen mainScreen].traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark;
}

void MBSetDarkModeEnabled(BOOL enabled) {
    [NSThread detachNewThreadSelector:@selector(bgSetDarkMode:)
                             toTarget:[MBBackgroundRunner class]
                           withObject:@(enabled)];
}

BOOL MBIsLowPowerModeEnabled(void) {
    return [[NSProcessInfo processInfo] isLowPowerModeEnabled];
}

void MBSetLowPowerModeEnabled(BOOL enabled) {
    [NSThread detachNewThreadSelector:@selector(bgSetLowPower:)
                             toTarget:[MBBackgroundRunner class]
                           withObject:@(enabled)];
}

BOOL MBIsAirplaneModeEnabled(void) {
    @try {
        dlopen("/System/Library/PrivateFrameworks/AppSupport.framework/AppSupport", RTLD_LAZY);
        Class cls = MBClassNamed(@"RadiosPreferences");
        if (cls) {
            id prefs = [[cls alloc] init];
            if (prefs && [prefs respondsToSelector:@selector(airplaneMode)]) {
                return [prefs airplaneMode];
            }
        }
    } @catch (NSException *ex) {}
    return NO;
}

void MBSetAirplaneModeEnabled(BOOL enabled) {
    [NSThread detachNewThreadSelector:@selector(bgSetAirplane:)
                             toTarget:[MBBackgroundRunner class]
                           withObject:@(enabled)];
}

NSString *MBPrimaryIPv4Address(void) {
    NSString *result = nil;
    struct ifaddrs *addrs = NULL;
    if (getifaddrs(&addrs) == 0 && addrs) {
        for (struct ifaddrs *cur = addrs; cur != NULL; cur = cur->ifa_next) {
            if (!cur->ifa_addr || cur->ifa_addr->sa_family != AF_INET) continue;
            if (!(cur->ifa_flags & IFF_UP)) continue;
            if (!cur->ifa_name) continue;
            if (strcmp(cur->ifa_name, "en0") == 0 || strcmp(cur->ifa_name, "en1") == 0) {
                char buf[INET_ADDRSTRLEN] = {0};
                struct sockaddr_in *sin = (struct sockaddr_in *)cur->ifa_addr;
                if (inet_ntop(AF_INET, &sin->sin_addr, buf, sizeof(buf))) {
                    result = [NSString stringWithUTF8String:buf];
                    break;
                }
            }
        }
        freeifaddrs(addrs);
    }
    return result ?: @"未分配";
}

BOOL MBIsVPNConnected(NSString **outIface, NSString **outIP) {
    BOOL connected = NO;
    NSString *foundIface = nil;
    NSString *foundIP = nil;
    struct ifaddrs *addrs = NULL;
    if (getifaddrs(&addrs) == 0 && addrs) {
        for (struct ifaddrs *cur = addrs; cur != NULL; cur = cur->ifa_next) {
            if (!cur->ifa_name || !cur->ifa_addr) continue;
            unsigned int flags = cur->ifa_flags;
            if (!(flags & IFF_UP) || !(flags & IFF_RUNNING)) continue;
            const char *name = cur->ifa_name;
            BOOL isTunnel = (strncmp(name, "utun", 4) == 0 ||
                             strncmp(name, "ppp", 3) == 0 ||
                             strncmp(name, "ipsec", 5) == 0 ||
                             strncmp(name, "tap", 3) == 0 ||
                             strncmp(name, "tun", 3) == 0);
            if (!isTunnel) continue;
            if (cur->ifa_addr->sa_family == AF_INET) {
                struct sockaddr_in *sin = (struct sockaddr_in *)cur->ifa_addr;
                uint32_t ip = ntohl(sin->sin_addr.s_addr);
                if (ip != 0 && (ip >> 24) != 127 && (ip >> 16) != 0xA9FE) {
                    char buf[INET_ADDRSTRLEN] = {0};
                    if (inet_ntop(AF_INET, &sin->sin_addr, buf, sizeof(buf))) {
                        connected = YES;
                        foundIface = [NSString stringWithUTF8String:name];
                        foundIP = [NSString stringWithUTF8String:buf];
                        break;
                    }
                }
            } else if (cur->ifa_addr->sa_family == AF_INET6 && !connected) {
                struct sockaddr_in6 *sin6 = (struct sockaddr_in6 *)cur->ifa_addr;
                const uint8_t *b = sin6->sin6_addr.s6_addr;
                BOOL isLinkLocal = (b[0] == 0xFE && (b[1] & 0xC0) == 0x80);
                BOOL isLoopback = (b[0] == 0 && b[1] == 0 && b[15] == 1);
                if (!isLinkLocal && !isLoopback && (b[0] != 0)) {
                    char buf[INET6_ADDRSTRLEN] = {0};
                    if (inet_ntop(AF_INET6, &sin6->sin6_addr, buf, sizeof(buf))) {
                        connected = YES;
                        foundIface = [NSString stringWithUTF8String:name];
                        foundIP = [NSString stringWithUTF8String:buf];
                    }
                }
            }
        }
        freeifaddrs(addrs);
    }
    if (outIface) *outIface = foundIface;
    if (outIP) *outIP = foundIP;
    return connected;
}

UIColor *MBBigSurAccentBlue(void) {
    return [UIColor colorWithRed:0.0f green:0.478f blue:1.0f alpha:1.0f];
}

UIColor *MBElCapitanBlueColor(void) {
    return MBBigSurAccentBlue();
}

UIImage *MBBigSurSliderThumbImage(void) {
    static UIImage *cached = nil;
    if (cached) return cached;
    CGSize sz = CGSizeMake(22.0f, 22.0f);
    UIGraphicsBeginImageContextWithOptions(sz, NO, 0.0f);
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (ctx) {
        CGRect r = CGRectMake(2.0f, 2.0f, 18.0f, 18.0f);
        CGContextSetShadowWithColor(ctx, CGSizeMake(0, 1.0f), 2.5f, [[UIColor blackColor] colorWithAlphaComponent:0.22f].CGColor);
        [[UIColor whiteColor] setFill];
        CGContextFillEllipseInRect(ctx, r);
        CGContextSetShadowWithColor(ctx, CGSizeZero, 0, NULL);
        [[[UIColor blackColor] colorWithAlphaComponent:0.12f] setStroke];
        CGContextSetLineWidth(ctx, 0.5f);
        CGContextStrokeEllipseInRect(ctx, r);
    }
    cached = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return cached;
}

UIImage *MBElCapitanSliderThumbImage(void) {
    return MBBigSurSliderThumbImage();
}

UIView *MBBigSurMakeHeaderSwitchRow(NSString *title, BOOL isOn, id target, SEL action, UISwitch **outSwitch) {
    UIView *box = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 244.0f, 34.0f)];
    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 178.0f, 34.0f)];
    lbl.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    lbl.font = [UIFont systemFontOfSize:14.0f weight:UIFontWeightSemibold];
    lbl.textColor = [MBTheme menuBarTextColor];
    lbl.text = title;
    [box addSubview:lbl];

    UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectZero];
    sw.on = isOn;
    sw.onTintColor = MBBigSurAccentBlue();
    sw.transform = CGAffineTransformMakeScale(0.72f, 0.72f);
    sw.center = CGPointMake(224.0f, 17.0f);
    sw.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
    if (target && action) {
        [sw addTarget:target action:action forControlEvents:UIControlEventValueChanged];
    }
    [box addSubview:sw];
    if (outSwitch) *outSwitch = sw;
    return box;
}

UIView *MBBigSurMakeSliderControl(NSString *title,
                                  NSString *leftSymbol,
                                  NSString *rightSymbol,
                                  float value,
                                  float minVal,
                                  float maxVal,
                                  id target,
                                  SEL action,
                                  UILabel **outValueLabel,
                                  UISlider **outSlider) {
    BOOL dark = [MBTheme isDark];
    UIView *box = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 244.0f, 56.0f)];

    UILabel *titleLbl = [[UILabel alloc] initWithFrame:CGRectMake(0, 2.0f, 175.0f, 18.0f)];
    titleLbl.font = [UIFont systemFontOfSize:13.0f weight:UIFontWeightSemibold];
    titleLbl.textColor = [MBTheme menuBarTextColor];
    titleLbl.text = title;
    [box addSubview:titleLbl];

    UILabel *valLbl = [[UILabel alloc] initWithFrame:CGRectMake(176.0f, 2.0f, 68.0f, 18.0f)];
    valLbl.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    valLbl.font = [UIFont monospacedDigitSystemFontOfSize:12.0f weight:UIFontWeightMedium];
    valLbl.textColor = [MBTheme menuBarSecondaryTextColor];
    valLbl.textAlignment = NSTextAlignmentRight;
    valLbl.text = [NSString stringWithFormat:@"%d%%", (int)roundf(value * 100.0f)];
    [box addSubview:valLbl];

    // macOS Big Sur Control Center pill capsule background for slider
    UIView *pill = [[UIView alloc] initWithFrame:CGRectMake(0, 26.0f, 244.0f, 24.0f)];
    pill.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    pill.backgroundColor = dark
        ? [[UIColor whiteColor] colorWithAlphaComponent:0.12f]
        : [[UIColor blackColor] colorWithAlphaComponent:0.07f];
    pill.layer.cornerRadius = 12.0f;
    pill.layer.borderWidth = 0.5f;
    pill.layer.borderColor = dark
        ? [[UIColor whiteColor] colorWithAlphaComponent:0.10f].CGColor
        : [[UIColor blackColor] colorWithAlphaComponent:0.08f].CGColor;
    [box addSubview:pill];

    UIImageSymbolConfiguration *symCfg = [UIImageSymbolConfiguration configurationWithPointSize:11.0f weight:UIImageSymbolWeightSemibold];
    UIImageView *leftIv = [[UIImageView alloc] initWithFrame:CGRectMake(7.0f, 4.0f, 16.0f, 16.0f)];
    leftIv.contentMode = UIViewContentModeScaleAspectFit;
    leftIv.image = [[UIImage systemImageNamed:leftSymbol withConfiguration:symCfg] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    leftIv.tintColor = [MBTheme menuBarSecondaryTextColor];
    [pill addSubview:leftIv];

    UIImageView *rightIv = [[UIImageView alloc] initWithFrame:CGRectMake(221.0f, 4.0f, 16.0f, 16.0f)];
    rightIv.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    rightIv.contentMode = UIViewContentModeScaleAspectFit;
    rightIv.image = [[UIImage systemImageNamed:rightSymbol withConfiguration:symCfg] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    rightIv.tintColor = [MBTheme menuBarSecondaryTextColor];
    [pill addSubview:rightIv];

    UISlider *slider = [[UISlider alloc] initWithFrame:CGRectMake(26.0f, 0, 192.0f, 24.0f)];
    slider.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    slider.minimumValue = minVal;
    slider.maximumValue = maxVal;
    slider.value = value;
    slider.minimumTrackTintColor = dark ? [UIColor whiteColor] : MBBigSurAccentBlue();
    slider.maximumTrackTintColor = [UIColor clearColor];
    [slider setThumbImage:MBBigSurSliderThumbImage() forState:UIControlStateNormal];
    if (target && action) {
        [slider addTarget:target action:action forControlEvents:UIControlEventValueChanged];
    }
    [pill addSubview:slider];

    if (outValueLabel) *outValueLabel = valLbl;
    if (outSlider) *outSlider = slider;
    return box;
}


#pragma mark - Real System Display Brightness (BackBoardServices on iPadOS 15 SpringBoard)

typedef float (*MBBKSGetBrightFn)(void);
typedef void (*MBBKSSetBrightFn)(float level, int unknown);
typedef CFTypeRef (*MBBKSTxCreateFn)(CFAllocatorRef allocator);

static BOOL gBKSLoaded = NO;
static MBBKSGetBrightFn gBKSGetBright = NULL;
static MBBKSSetBrightFn gBKSSetImplicit = NULL;
static MBBKSSetBrightFn gBKSSetBright = NULL;
static MBBKSTxCreateFn gBKSTxCreate = NULL;

static void MBLoadBackBoardBrightnessOnce(void) {
    if (gBKSLoaded) return;
    gBKSLoaded = YES;
    void *h = dlopen("/System/Library/PrivateFrameworks/BackBoardServices.framework/BackBoardServices", RTLD_LAZY);
    if (!h) return;
    gBKSGetBright = (MBBKSGetBrightFn)dlsym(h, "BKSDisplayBrightnessGetCurrent");
    gBKSSetImplicit = (MBBKSSetBrightFn)dlsym(h, "BKSDisplayBrightnessSetWithImplicitTransaction");
    gBKSSetBright = (MBBKSSetBrightFn)dlsym(h, "BKSDisplayBrightnessSet");
    gBKSTxCreate = (MBBKSTxCreateFn)dlsym(h, "BKSDisplayBrightnessTransactionCreate");
}

float MBGetSystemBrightness(void) {
    MBLoadBackBoardBrightnessOnce();
    if (gBKSGetBright) {
        float v = gBKSGetBright();
        if (v >= 0.0f && v <= 1.0f) return v;
    }
    CGFloat sb = [UIScreen mainScreen].brightness;
    if (sb >= 0.0f && sb <= 1.0f) return (float)sb;
    return 0.5f;
}

void MBSetSystemBrightness(float level) {
    if (level < 0.01f) level = 0.01f;
    if (level > 1.0f) level = 1.0f;
    MBLoadBackBoardBrightnessOnce();
    BOOL applied = NO;
    if (gBKSSetImplicit) {
        gBKSSetImplicit(level, 1);
        applied = YES;
    } else if (gBKSTxCreate && gBKSSetBright) {
        CFTypeRef tx = gBKSTxCreate(kCFAllocatorDefault);
        gBKSSetBright(level, 1);
        if (tx) CFRelease(tx);
        applied = YES;
    } else if (gBKSSetBright) {
        gBKSSetBright(level, 1);
        applied = YES;
    }
    if (!applied) {
        [UIScreen mainScreen].brightness = (CGFloat)level;
    }
}
