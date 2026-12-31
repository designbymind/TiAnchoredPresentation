#import <UIKit/UIKit.h>

// Separate UIKit's touch target from Titanium's visual wrapper. Neither is owned
// by the dimmer, so detached/recycled content is not retained by cutout tracking.
@interface TiAnchoredpresentationDimmingExclusion : NSObject
@property (nonatomic, weak) UIView *view;
@property (nonatomic, weak) UIView *shapeView;
@property (nonatomic, weak) UIBarButtonItem *barItem;
@property (nonatomic, copy) NSString *shape;
@property (nonatomic, assign) CGFloat cornerRadius;
@property (nonatomic, assign) CGFloat padding;
@end

// A noninteractive visual layer. UIPopoverPresentationController owns all touches.
@interface TiAnchoredpresentationDimmingView : UIView
@property (nonatomic, copy) void (^cutoutDidUpdate)(void);
@property (nonatomic, readonly) CGRect spotlightFrame;
@property (nonatomic, assign) BOOL drawsDimmingCutouts;
- (instancetype)initWithWindow:(UIWindow *)window opacity:(CGFloat)opacity excludedViews:(NSArray<UIView *> *)views;
- (instancetype)initWithWindow:(UIWindow *)window opacity:(CGFloat)opacity exclusions:(NSArray<TiAnchoredpresentationDimmingExclusion *> *)exclusions;
- (void)moveSpotlightTo:(TiAnchoredpresentationDimmingExclusion *)exclusion completion:(void (^)(void))completion;
- (BOOL)hasVisibleCutout;
// Apply the same tracked geometry directly to UIKit's blur, independently of dimming.
- (void)maskBlurView:(UIVisualEffectView *)blurView;
- (void)removeOverlay;
@end
