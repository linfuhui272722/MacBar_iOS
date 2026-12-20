#import <UIKit/UIKit.h>
#import "MBCore.h"

NS_ASSUME_NONNULL_BEGIN

@protocol MBMenuBarViewDelegate <NSObject>
- (void)menuBarView:(id)barView didRequestMenu:(MBMenu *)menu fromSourceRect:(CGRect)rect tag:(NSString *)tag;
@end

@interface MBMenuBarView : UIView

@property (nonatomic, weak, nullable) id<MBMenuBarViewDelegate> delegate;

- (void)updateFrontmostApplication:(NSString *)bundleID displayName:(NSString *)name;
- (void)reloadStatusItems;
- (void)applyTheme;
- (void)setActiveMenuTag:(nullable NSString *)tag;

@end

NS_ASSUME_NONNULL_END
