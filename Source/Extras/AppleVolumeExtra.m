#import "MBMenuBarController.h"
#import "AppleVolumeExtra.h"
#import "MBTheme.h"
#import "MBLog.h"
#import "MBPrivateDecls.h"

@interface AppleVolumeExtra ()
@property (nonatomic, strong) UIImageView *iconView;
@property (nonatomic, strong) UILabel *sliderPctLabel;
@property (nonatomic, strong) UISlider *volumeSlider;
@property (nonatomic, strong) NSTimer *timer;
@property (nonatomic, assign) float volume;
@property (nonatomic, assign) float lastNonZeroVolume;
@end

@implementation AppleVolumeExtra

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:CGRectMake(0, 0, 26.0f, MBMenuBarHeight())])) {
        _iconView = [[UIImageView alloc] initWithFrame:CGRectMake(4.0f, 3.0f, 18.0f, MBMenuBarHeight() - 6.0f)];
        _iconView.contentMode = UIViewContentModeScaleAspectFit;
        _iconView.tintColor = [MBTheme menuBarTextColor];
        [self.menuExtraView addSubview:_iconView];

        _lastNonZeroVolume = 0.5f;
        [self _refresh];
        self.menu = [self _buildMenu];

        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(_refresh)
                                                     name:@"AVSystemController_SystemVolumeDidChangeNotification"
                                                   object:nil];
        _timer = [NSTimer scheduledTimerWithTimeInterval:3.0 target:self selector:@selector(_refresh) userInfo:nil repeats:YES];
    }
    return self;
}

- (void)dealloc {
    [_timer invalidate];
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)setActiveHighlight:(BOOL)active { [self _updateIcon]; }

- (float)_readSystemVolume {
    @try {
        Class cls = MBClassNamed(@"AVSystemController");
        if (cls && [cls respondsToSelector:@selector(sharedAVSystemController)]) {
            id ctrl = [cls sharedAVSystemController];
            if ([ctrl respondsToSelector:@selector(getVolume:forCategory:)]) {
                float v = 0.0f;
                if ([ctrl getVolume:&v forCategory:@"Audio/Video"]) return MAX(0.0f, MIN(1.0f, v));
            }
        }
        Class avCls = MBClassNamed(@"AVAudioSession");
        if (avCls && [avCls respondsToSelector:@selector(sharedInstance)]) {
            id sess = [avCls performSelector:@selector(sharedInstance)];
            if (sess && [sess respondsToSelector:@selector(outputVolume)]) {
                return [[sess valueForKey:@"outputVolume"] floatValue];
            }
        }
    } @catch (NSException *ex) {}
    return _volume;
}

- (NSString *)_currentOutputDeviceName {
    @try {
        Class avCls = MBClassNamed(@"AVAudioSession");
        if (avCls && [avCls respondsToSelector:@selector(sharedInstance)]) {
            id sess = [avCls performSelector:@selector(sharedInstance)];
            id route = [sess valueForKey:@"currentRoute"];
            NSArray *outputs = [route valueForKey:@"outputs"];
            NSString *name = [outputs.firstObject valueForKey:@"portName"];
            if (name.length > 0) return name;
        }
    } @catch (NSException *ex) {}
    return @"内置扬声器";
}

- (NSString *)_symbolForOutput:(NSString *)name {
    NSString *low = name.lowercaseString ?: @"";
    if ([low containsString:@"airpods"]) return @"airpodspro";
    if ([low containsString:@"headphone"] || [low containsString:@"耳机"] || [low containsString:@"beats"]) return @"headphones";
    return @"hifispeaker.fill";
}

- (void)_writeSystemVolume:(float)v {
    v = MAX(0.0f, MIN(1.0f, v));
    _volume = v;
    if (v > 0.02f) _lastNonZeroVolume = v;
    @try {
        Class cls = MBClassNamed(@"AVSystemController");
        if (cls && [cls respondsToSelector:@selector(sharedAVSystemController)]) {
            id ctrl = [cls sharedAVSystemController];
            if ([ctrl respondsToSelector:@selector(setVolumeTo:forCategory:)]) {
                [ctrl setVolumeTo:v forCategory:@"Audio/Video"];
            }
        }
    } @catch (NSException *ex) {}
    [self _updateIcon];
}

- (void)_refresh {
    if (![NSThread isMainThread]) {
        [self performSelectorOnMainThread:@selector(_refresh) withObject:nil waitUntilDone:NO];
        return;
    }
    _volume = [self _readSystemVolume];
    if (_volume > 0.02f) _lastNonZeroVolume = _volume;
    [self _updateIcon];
}

- (void)_updateIcon {
    NSString *sym = @"speaker.wave.2.fill";
    if (_volume <= 0.005f) sym = @"speaker.slash.fill";
    else if (_volume < 0.34f) sym = @"speaker.wave.1.fill";
    else if (_volume < 0.67f) sym = @"speaker.wave.2.fill";
    else sym = @"speaker.wave.3.fill";

    UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:13.5f weight:UIImageSymbolWeightMedium];
    UIImage *img = [UIImage systemImageNamed:sym withConfiguration:cfg];
    _iconView.image = [img imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    _iconView.tintColor = (_volume <= 0.005f) ? [MBTheme menuBarSecondaryTextColor] : [MBTheme menuBarTextColor];
}

- (void)themeDidChange { [self _updateIcon]; }

- (void)menuWillOpen {
    [self _refresh];
    self.menu = [self _buildMenu];
}

- (MBMenu *)_buildMenu {
    MBMenu *m = [[MBMenu alloc] initWithTitle:@"声音"];
    m.popoverStyle = YES;

    UILabel *pctLbl = nil;
    UISlider *sl = nil;
    UIView *sliderBox = MBBigSurMakeSliderControl(@"声音",
                                                  @"speaker.fill",
                                                  @"speaker.wave.3.fill",
                                                  _volume, 0.0f, 1.0f,
                                                  self, @selector(_sliderChanged:),
                                                  &pctLbl, &sl);
    _sliderPctLabel = pctLbl;
    _volumeSlider = sl;
    [m addItem:[MBMenuItem itemWithCustomView:sliderBox height:58.0f]];
    [m addItem:[MBMenuItem separatorItem]];

    [m addItem:[MBMenuItem headerItemWithTitle:@"输出"]];
    NSString *outName = [self _currentOutputDeviceName];
    MBMenuItem *outDev = [m addBadgeItemWithTitle:outName
                                             icon:[self _symbolForOutput:outName]
                                       badgeColor:MBBigSurAccentBlue()
                                         subtitle:@"当前音频输出"
                                           action:nil
                                           target:nil];
    outDev.enabled = NO;

    [m addItem:[MBMenuItem separatorItem]];
    BOOL isMuted = (_volume <= 0.005f);
    MBMenuItem *muteItem = [m addItemWithTitle:(isMuted ? @"取消静音" : @"静音")
                                          icon:(isMuted ? @"speaker.wave.2.fill" : @"speaker.slash.fill")
                                        action:@selector(_toggleMute)
                                        target:self];
    muteItem.state = isMuted ? 1 : 0;

    [m addItem:[MBMenuItem separatorItem]];
    [m addItemWithTitle:@"声音偏好设置…" icon:@"gearshape" action:@selector(_openSoundPrefs) target:self];
    return m;
}

- (void)_sliderChanged:(UISlider *)slider {
    [self _writeSystemVolume:slider.value];
    if (_sliderPctLabel) {
        _sliderPctLabel.text = [NSString stringWithFormat:@"%d%%", (int)roundf(_volume * 100.0f)];
    }
}

- (void)_toggleMute {
    if (_volume <= 0.005f) [self _writeSystemVolume:(_lastNonZeroVolume > 0.05f ? _lastNonZeroVolume : 0.5f)];
    else [self _writeSystemVolume:0.0f];
}

- (void)_openSoundPrefs { [[MBMenuBarController sharedController] showSystemPreferencesPane:@"sound"]; }

@end
