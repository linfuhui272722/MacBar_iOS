#import <UIKit/UIKit.h>
#import "MBCore.h"

NS_ASSUME_NONNULL_BEGIN

@class MBMenuPopupView;

@protocol MBMenuPopupViewDelegate <NSObject>
- (void)menuPopupDidRequestDismiss:(MBMenuPopupView *)popup;
@end

@interface MBMenuPopupView : UIView

@property (nonatomic, weak, nullable) id<MBMenuPopupViewDelegate> delegate;
@property (nonatomic, readonly) MBMenu *menu;

- (instancetype)initWithMenu:(MBMenu *)menu;
- (CGSize)preferredSizeForMaxWidth:(CGFloat)maxWidth;
- (void)presentAnimated;
- (void)dismissAnimated;

@end

NS_ASSUME_NONNULL_END
