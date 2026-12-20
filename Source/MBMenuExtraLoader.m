#import "MBMenuExtraLoader.h"
#import "MBCore.h"
#import "MBLog.h"

@interface MBMenuExtraLoader ()
@property (nonatomic, strong) NSMutableArray<MBMenuExtra *> *loadedExtras;
@end

@implementation MBMenuExtraLoader

+ (instancetype)sharedLoader {
    static MBMenuExtraLoader *inst = nil;
    @synchronized(self) {
        if (!inst) inst = [[MBMenuExtraLoader alloc] init];
    }
    return inst;
}

- (instancetype)init {
    if ((self = [super init])) {
        _loadedExtras = [NSMutableArray array];
    }
    return self;
}

- (void)loadAutoloadedExtras {
    if (_loadedExtras.count > 0) return;

    // Right-to-left order matching OS X El Capitan 10.11 SystemUIServer:
    // Clock (rightmost) <- Battery <- Volume <- Wi-Fi <- Bluetooth <- VPN <- Displays
    NSArray<NSString *> *extraClasses = @[
        @"AppleClockExtra",
        @"BatteryExtra",
        @"AppleVolumeExtra",
        @"AirPortExtra",
        @"AppleBluetoothExtra",
        @"AppleVPNExtra",
        @"DisplaysExtra"
    ];

    MBStatusBar *sb = [MBStatusBar systemStatusBar];
    for (NSString *clsName in extraClasses) {
        @try {
            Class cls = MBClassNamed(clsName);
            if (!cls) {
                MBLog(@"Extra class not found: %@", clsName);
                continue;
            }
            MBMenuExtra *extra = [[cls alloc] initWithFrame:CGRectZero];
            if (!extra) continue;
            MBStatusItem *item = [sb statusItemWithLength:MBVariableStatusItemLength];
            item.menuExtra = extra;
            item.menu = extra.menu;
            item.view = extra.menuExtraView;
            extra.statusItem = item;
            [item _adjustLength];
            [_loadedExtras addObject:extra];
        } @catch (NSException *ex) {
            MBLog(@"Error loading extra %@: %@", clsName, ex);
        }
    }
    MBLog(@"loadAutoloadedExtras: loaded %lu extras", (unsigned long)_loadedExtras.count);
}

@end
