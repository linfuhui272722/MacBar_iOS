#import "MBMenuBarController.h"
#import "AppleClockExtra.h"
#import "MBTheme.h"
#import "MBLog.h"
#include <math.h>

@interface MBAnalogClockView : UIView
@property (nonatomic, assign) NSInteger hour;
@property (nonatomic, assign) NSInteger minute;
@property (nonatomic, strong) UIColor *strokeColor;
@end

@implementation MBAnalogClockView

- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx) return;
    UIColor *c = self.strokeColor ?: [UIColor labelColor];
    [c setStroke];
    [c setFill];

    CGFloat side = MIN(rect.size.width, rect.size.height) - 4.0f;
    CGPoint center = CGPointMake(CGRectGetMidX(rect), CGRectGetMidY(rect));
    CGFloat r = side * 0.5f;

    CGContextSetLineWidth(ctx, 1.3f);
    CGContextAddArc(ctx, center.x, center.y, r, 0, (CGFloat)(M_PI * 2.0), 0);
    CGContextStrokePath(ctx);

    CGFloat minAngle = (CGFloat)((self.minute / 60.0) * M_PI * 2.0 - M_PI_2);
    CGFloat hrAngle = (CGFloat)((((self.hour % 12) + self.minute / 60.0) / 12.0) * M_PI * 2.0 - M_PI_2);

    CGContextSetLineCap(ctx, kCGLineCapRound);
    CGContextSetLineWidth(ctx, 1.5f);
    CGContextMoveToPoint(ctx, center.x, center.y);
    CGContextAddLineToPoint(ctx, center.x + cosf(hrAngle) * (r * 0.52f), center.y + sinf(hrAngle) * (r * 0.52f));
    CGContextStrokePath(ctx);

    CGContextSetLineWidth(ctx, 1.2f);
    CGContextMoveToPoint(ctx, center.x, center.y);
    CGContextAddLineToPoint(ctx, center.x + cosf(minAngle) * (r * 0.74f), center.y + sinf(minAngle) * (r * 0.74f));
    CGContextStrokePath(ctx);
}

@end

@interface AppleClockExtra ()
@property (nonatomic, strong) UILabel *label;
@property (nonatomic, strong) MBAnalogClockView *analogView;
@property (nonatomic, strong) NSTimer *timer;
@property (nonatomic, strong) NSDateFormatter *barFormatter;
@property (nonatomic, strong) NSDateFormatter *fullDateFormatter;
@property (nonatomic, assign) BOOL analogMode;
@property (nonatomic, assign) BOOL showDate;
@property (nonatomic, assign) BOOL showWeekday;
@property (nonatomic, assign) BOOL showSeconds;
@property (nonatomic, assign) BOOL use24Hour;
@end

@implementation AppleClockExtra

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:CGRectMake(0, 0, 108.0f, MBMenuBarHeight())])) {
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        _analogMode = [ud boolForKey:@"MBClockAnalog"];
        _showDate = ([ud objectForKey:@"MBClockShowDate"] != nil) ? [ud boolForKey:@"MBClockShowDate"] : YES;
        _showWeekday = ([ud objectForKey:@"MBClockShowWeekday"] != nil) ? [ud boolForKey:@"MBClockShowWeekday"] : YES;
        _showSeconds = [ud boolForKey:@"MBClockShowSeconds"];
        _use24Hour = ([ud objectForKey:@"MBClock24Hour"] != nil) ? [ud boolForKey:@"MBClock24Hour"] : YES;

        _barFormatter = [[NSDateFormatter alloc] init];
        _barFormatter.locale = [NSLocale currentLocale];
        _fullDateFormatter = [[NSDateFormatter alloc] init];
        _fullDateFormatter.locale = [NSLocale currentLocale];
        _fullDateFormatter.dateStyle = NSDateFormatterFullStyle;
        _fullDateFormatter.timeStyle = NSDateFormatterNoStyle;

        _label = [[UILabel alloc] initWithFrame:self.menuExtraView.bounds];
        _label.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        _label.textAlignment = NSTextAlignmentCenter;
        _label.font = [UIFont monospacedDigitSystemFontOfSize:12.5f weight:UIFontWeightMedium];
        _label.textColor = [MBTheme menuBarTextColor];
        [self.menuExtraView addSubview:_label];

        _analogView = [[MBAnalogClockView alloc] initWithFrame:CGRectMake(3.0f, 2.0f, 20.0f, MBMenuBarHeight() - 4.0f)];
        _analogView.backgroundColor = [UIColor clearColor];
        _analogView.strokeColor = [MBTheme menuBarTextColor];
        _analogView.hidden = YES;
        [self.menuExtraView addSubview:_analogView];

        [self _updateFormat];
        [self _tick];
        self.menu = [self _buildMenu];
        _timer = [NSTimer scheduledTimerWithTimeInterval:1.0 target:self selector:@selector(_tick) userInfo:nil repeats:YES];
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(_reloadClockPrefs) name:@"MBClockPrefsDidChange" object:nil];
    }
    return self;
}

- (void)dealloc { [_timer invalidate]; [[NSNotificationCenter defaultCenter] removeObserver:self]; }
- (void)_reloadClockPrefs {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    _showDate = ([ud objectForKey:@"MBClockShowDate"] != nil) ? [ud boolForKey:@"MBClockShowDate"] : YES;
    _showWeekday = ([ud objectForKey:@"MBClockShowWeekday"] != nil) ? [ud boolForKey:@"MBClockShowWeekday"] : YES;
    _showSeconds = [ud boolForKey:@"MBClockShowSeconds"];
    _use24Hour = ([ud objectForKey:@"MBClock24Hour"] != nil) ? [ud boolForKey:@"MBClock24Hour"] : YES;
    [self _updateFormat];
    [self _tick];
}

- (void)_updateFormat {
    NSMutableString *tmpl = [NSMutableString string];
    if (self.showDate) [tmpl appendString:@"MMMd "];
    if (self.showWeekday) [tmpl appendString:@"EEE "];
    if (self.use24Hour) {
        [tmpl appendString:(self.showSeconds ? @"HH:mm:ss" : @"HH:mm")];
    } else {
        [tmpl appendString:(self.showSeconds ? @"h:mm:ss a" : @"h:mm a")];
    }
    _barFormatter.dateFormat = [NSDateFormatter dateFormatFromTemplate:tmpl options:0 locale:[NSLocale currentLocale]];
}

- (void)_tick {
    NSDate *now = [NSDate date];
    CGFloat h = MBMenuBarHeight();
    if (self.analogMode) {
        _label.hidden = YES;
        _analogView.hidden = NO;
        NSCalendar *cal = [NSCalendar currentCalendar];
        NSDateComponents *c = [cal components:(NSCalendarUnitHour | NSCalendarUnitMinute) fromDate:now];
        if (_analogView.hour != c.hour || _analogView.minute != c.minute) {
            _analogView.hour = c.hour;
            _analogView.minute = c.minute;
            [_analogView setNeedsDisplay];
        }
        CGFloat newW = 26.0f;
        if (fabs(CGRectGetWidth(self.menuExtraView.bounds) - newW) > 1.0f) {
            self.menuExtraView.frame = CGRectMake(0, 0, newW, h);
            _analogView.frame = CGRectMake(3.0f, 2.0f, 20.0f, h - 4.0f);
            if (self.statusItem) [self.statusItem _adjustLength];
        }
        return;
    }

    _analogView.hidden = YES;
    _label.hidden = NO;
    NSString *text = [_barFormatter stringFromDate:now] ?: @"";
    if (![_label.text isEqualToString:text]) {
        _label.text = text;
        CGSize sz = [text sizeWithAttributes:@{NSFontAttributeName: _label.font}];
        CGFloat newW = ceil(sz.width) + 12.0f;
        if (fabs(CGRectGetWidth(self.menuExtraView.bounds) - newW) > 2.0f) {
            self.menuExtraView.frame = CGRectMake(0, 0, newW, h);
            if (self.statusItem) [self.statusItem _adjustLength];
        }
    }
}

- (void)setActiveHighlight:(BOOL)active { }

- (void)themeDidChange {
    _label.textColor = [MBTheme menuBarTextColor];
    _analogView.strokeColor = [MBTheme menuBarTextColor];
    [_analogView setNeedsDisplay];
}

- (void)menuWillOpen { self.menu = [self _buildMenu]; }

- (MBMenu *)_buildMenu {
    MBMenu *m = [[MBMenu alloc] initWithTitle:@"时钟"];
    m.popoverStyle = YES;

    NSString *full = [_fullDateFormatter stringFromDate:[NSDate date]] ?: @"";
    MBMenuItem *dateCard = [m addBadgeItemWithTitle:full
                                               icon:@"calendar"
                                         badgeColor:[UIColor systemRedColor]
                                           subtitle:@"当前系统日期"
                                             action:nil
                                             target:nil];
    dateCard.enabled = NO;
    [m addItem:[MBMenuItem separatorItem]];

    MBMenuItem *digItem = [m addItemWithTitle:@"数码时钟" icon:@"textformat.123" action:@selector(_setDigital) target:self];
    digItem.state = self.analogMode ? 0 : 1;
    MBMenuItem *anaItem = [m addItemWithTitle:@"模拟时钟" icon:@"clock" action:@selector(_setAnalog) target:self];
    anaItem.state = self.analogMode ? 1 : 0;

    [m addItem:[MBMenuItem separatorItem]];

    MBMenuItem *dItem = [m addItemWithTitle:@"显示日期" icon:@"calendar.badge.clock" action:@selector(_toggleDate) target:self];
    dItem.state = self.showDate ? 1 : 0;
    dItem.enabled = !self.analogMode;

    MBMenuItem *wItem = [m addItemWithTitle:@"显示星期" icon:@"calendar.day.timeline.left" action:@selector(_toggleWeekday) target:self];
    wItem.state = self.showWeekday ? 1 : 0;
    wItem.enabled = !self.analogMode;

    MBMenuItem *sItem = [m addItemWithTitle:@"显示秒数" icon:@"stopwatch" action:@selector(_toggleSeconds) target:self];
    sItem.state = self.showSeconds ? 1 : 0;
    sItem.enabled = !self.analogMode;

    MBMenuItem *h24Item = [m addItemWithTitle:@"使用 24 小时制" icon:@"clock.arrow.2.circlepath" action:@selector(_toggle24Hour) target:self];
    h24Item.state = self.use24Hour ? 1 : 0;
    h24Item.enabled = !self.analogMode;

    [m addItem:[MBMenuItem separatorItem]];
    [m addItemWithTitle:@"日期与时间偏好设置…" icon:@"gearshape" action:@selector(_openDateTimePrefs) target:self];
    return m;
}

- (void)_setDigital {
    self.analogMode = NO;
    [[NSUserDefaults standardUserDefaults] setBool:NO forKey:@"MBClockAnalog"];
    _label.text = @"";
    [self _tick];
}

- (void)_setAnalog {
    self.analogMode = YES;
    [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"MBClockAnalog"];
    [self _tick];
}

- (void)_toggleDate {
    self.showDate = !self.showDate;
    [[NSUserDefaults standardUserDefaults] setBool:self.showDate forKey:@"MBClockShowDate"];
    [self _updateFormat];
    [self _tick];
}

- (void)_toggleWeekday {
    self.showWeekday = !self.showWeekday;
    [[NSUserDefaults standardUserDefaults] setBool:self.showWeekday forKey:@"MBClockShowWeekday"];
    [self _updateFormat];
    [self _tick];
}

- (void)_toggleSeconds {
    self.showSeconds = !self.showSeconds;
    [[NSUserDefaults standardUserDefaults] setBool:self.showSeconds forKey:@"MBClockShowSeconds"];
    [self _updateFormat];
    [self _tick];
}

- (void)_toggle24Hour {
    self.use24Hour = !self.use24Hour;
    [[NSUserDefaults standardUserDefaults] setBool:self.use24Hour forKey:@"MBClock24Hour"];
    [self _updateFormat];
    [self _tick];
}

- (void)_openDateTimePrefs { [[MBMenuBarController sharedController] showSystemPreferencesPane:@"datetime"]; }

@end
