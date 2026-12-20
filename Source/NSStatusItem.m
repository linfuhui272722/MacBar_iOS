#import "MBCore.h"
#import "MBTheme.h"

@interface MBStatusItem ()
@property (nonatomic, weak) MBStatusBar *sb;
@property (nonatomic, strong) MBStatusBarButton *button;
@property (nonatomic) NSInteger priority;
@end

@implementation MBStatusItem

@synthesize length = _length;

- (instancetype)_initInStatusBar:(MBStatusBar *)statusBar
                      withLength:(CGFloat)length
                    withPriority:(NSInteger)priority {
    if ((self = [super init])) {
        _sb = statusBar;
        _length = length;
        _priority = priority;
        _enabled = YES;
        CGFloat w = (length == MBVariableStatusItemLength) ? 28.0f : length;
        _button = [[MBStatusBarButton alloc] initWithFrame:CGRectMake(0, 0, w, MBMenuBarHeight()) inStatusBar:statusBar];
        _button.statusItem = self;
        [_button addTarget:self action:@selector(_buttonTapped:) forControlEvents:UIControlEventTouchUpInside];
    }
    return self;
}

- (MBStatusBar *)statusBar { return _sb; }
- (MBStatusBarButton *)button { return _button; }

- (void)setLength:(CGFloat)length {
    if (_length == length) return;
    _length = length;
    [self _adjustLength];
}

- (void)setImage:(UIImage *)image {
    _image = image;
    [_button setImage:image forState:UIControlStateNormal];
    [self _adjustLength];
}

- (void)setTitle:(NSString *)title {
    _title = [title copy];
    [_button setTitle:_title forState:UIControlStateNormal];
    [self _adjustLength];
}

- (void)setView:(UIView *)view {
    if (_view && _view.superview == _button) {
        [_view removeFromSuperview];
    }
    _view = view;
    if (_view) {
        // Embed custom view inside _button with userInteractionEnabled=NO so
        // _button handles highlight & tap-to-open-menu cleanly!
        _view.userInteractionEnabled = NO;
        [_button addSubview:_view];
    }
    [self _adjustLength];
}

- (void)_buttonTapped:(MBStatusBarButton *)sender {
    if (!self.enabled) return;
    if (self.menuExtra) {
        [self.menuExtra menuWillOpen];
        if (self.menuExtra.menu) {
            self.menu = self.menuExtra.menu;
        }
    }
    if (self.menu) {
        [[NSNotificationCenter defaultCenter] postNotificationName:@"MBStatusItemMenuRequested" object:self];
    } else if (self.target && self.action && [self.target respondsToSelector:self.action]) {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Warc-performSelector-leaks"
        [self.target performSelector:self.action withObject:self];
#pragma clang diagnostic pop
    }
}

- (void)_adjustLength {
    CGFloat h = MBMenuBarHeight();
    if (self.view) {
        CGFloat w = (_length == MBVariableStatusItemLength) ? CGRectGetWidth(self.view.bounds) : _length;
        if (w < 20.0f) w = 24.0f;
        _button.frame = CGRectMake(0, 0, w, h);
        self.view.frame = _button.bounds;
    } else if (_length == MBVariableStatusItemLength) {
        [_button sizeToFit];
        CGRect f = _button.frame;
        f.size.width = MAX(24.0f, f.size.width + 10.0f);
        f.size.height = h;
        _button.frame = f;
    } else {
        _button.frame = CGRectMake(0, 0, _length, h);
    }
    [[NSNotificationCenter defaultCenter] postNotificationName:@"MBStatusBarItemsDidChange" object:self.statusBar];
}

@end
