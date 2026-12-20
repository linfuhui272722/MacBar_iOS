#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

@interface SBApplication : NSObject
- (nullable NSString *)bundleIdentifier;
- (nullable NSString *)displayName;
@end

@interface SpringBoard : UIApplication
- (nullable SBApplication *)_accessibilityFrontMostApplication;
- (void)_simulateLockButtonPress;
- (void)_simulateHomeButtonPress;
- (void)takeScreenshot;
@end

@interface SBOrientationLockManager : NSObject
+ (instancetype)sharedInstance;
- (BOOL)isUserLocked;
- (BOOL)isLocked;
- (void)lock;
- (void)unlock;
@end

@interface SBWiFiManager : NSObject
+ (instancetype)sharedInstance;
- (BOOL)wiFiEnabled;
- (void)setWiFiEnabled:(BOOL)enabled;
- (nullable NSString *)currentNetworkName;
- (int)signalStrengthBars;
@end

@interface AVSystemController : NSObject
+ (instancetype)sharedAVSystemController;
- (BOOL)getVolume:(float *)volume forCategory:(NSString *)category;
- (BOOL)setVolumeTo:(float)volume forCategory:(NSString *)category;
@end

@interface FBSystemService : NSObject
+ (instancetype)sharedInstance;
- (void)exitAndRelaunch:(BOOL)relaunch;
@end

@interface LSApplicationWorkspace : NSObject
+ (instancetype)defaultWorkspace;
- (BOOL)openSensitiveURL:(NSURL *)url withOptions:(nullable NSDictionary *)options;
- (BOOL)openURL:(NSURL *)url withOptions:(nullable NSDictionary *)options;
- (BOOL)openApplicationWithBundleID:(NSString *)bundleID;
@end

@interface BluetoothDevice : NSObject
- (NSString *)name;
- (NSString *)address;
- (BOOL)connected;
@end

@interface BluetoothManager : NSObject
+ (instancetype)sharedInstance;
- (BOOL)powered;
- (BOOL)enabled;
- (BOOL)setPowered:(BOOL)powered;
- (BOOL)setEnabled:(BOOL)enabled;
- (NSArray<BluetoothDevice *> *)connectedDevices;
- (NSArray<BluetoothDevice *> *)pairedDevices;
- (void)connectDevice:(BluetoothDevice *)device;
- (void)disconnectDevice:(BluetoothDevice *)device;
@end

@interface _CDBatterySaver : NSObject
+ (instancetype)batterySaver;
- (NSInteger)getPowerMode;
- (BOOL)setPowerMode:(NSInteger)mode error:(NSError **)error;
@end

@interface UISUserInterfaceStyleMode : NSObject
@property (nonatomic, assign) NSInteger modeValue;
@end

@interface RadiosPreferences : NSObject
- (BOOL)airplaneMode;
- (void)setAirplaneMode:(BOOL)enabled;
@end
