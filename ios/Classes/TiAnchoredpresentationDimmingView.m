#import "TiAnchoredpresentationDimmingView.h"
#import <QuartzCore/QuartzCore.h>

@implementation TiAnchoredpresentationDimmingExclusion
@end

@class TiAnchoredpresentationDimmingView;
@interface TiAnchoredpresentationDimmingTick : NSObject
@property (nonatomic, weak) TiAnchoredpresentationDimmingView *view;
- (void)tick:(CADisplayLink *)link;
@end

@interface TiAnchoredpresentationDimmingView ()
@property (nonatomic, assign) CGFloat dimmingOpacity;
@property (nonatomic, copy) NSArray<TiAnchoredpresentationDimmingExclusion *> *exclusions;
@property (nonatomic, copy) NSArray<NSArray<UIBezierPath *> *> *cutouts;
@property (nonatomic, strong) CADisplayLink *displayLink;
@property (nonatomic, assign) CGRect previousSpotlightBounds;
@property (nonatomic, assign) CFTimeInterval spotlightStart;
@property (nonatomic, copy) void (^spotlightCompletion)(void);
@property (nonatomic, readwrite) CGRect spotlightFrame;
@property (nonatomic, weak) UIVisualEffectView *maskedBlurView;
@property (nonatomic, assign) CGRect blurMaskBounds;
- (void)updateCutouts;
- (CGAffineTransform)transformFromBounds:(CGRect)source toBounds:(CGRect)destination;
@end

@implementation TiAnchoredpresentationDimmingTick
- (void)tick:(CADisplayLink *)link
{
  TiAnchoredpresentationDimmingView *view = self.view;
  if (view == nil) [link invalidate];
  else [view updateCutouts];
}
@end

@implementation TiAnchoredpresentationDimmingView
- (instancetype)initWithWindow:(UIWindow *)window opacity:(CGFloat)opacity excludedViews:(NSArray<UIView *> *)views
{
  NSMutableArray *exclusions = [NSMutableArray array];
  for (UIView *view in views) {
    TiAnchoredpresentationDimmingExclusion *exclusion = [TiAnchoredpresentationDimmingExclusion new];
    exclusion.view = view;
    exclusion.shapeView = view;
    exclusion.shape = @"auto";
    [exclusions addObject:exclusion];
  }
  return [self initWithWindow:window opacity:opacity exclusions:exclusions];
}
- (instancetype)initWithWindow:(UIWindow *)window opacity:(CGFloat)opacity exclusions:(NSArray<TiAnchoredpresentationDimmingExclusion *> *)exclusions
{
  self = [super initWithFrame:window.bounds];
  if (self) {
    self.backgroundColor = UIColor.clearColor;
    self.opaque = NO;
    self.userInteractionEnabled = NO;
    self.accessibilityElementsHidden = YES;
    self.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.contentMode = UIViewContentModeRedraw;
    self.dimmingOpacity = opacity;
    self.drawsDimmingCutouts = YES;
    self.blurMaskBounds = CGRectNull;
    self.exclusions = exclusions ?: @[];
  }
  return self;
}
- (void)didMoveToWindow
{
  [super didMoveToWindow];
  [self.displayLink invalidate];
  self.displayLink = nil;
  [self updateCutouts];
  if (self.window != nil && self.exclusions.count > 0) {
    // A weak forwarding target avoids a display-link/view ownership cycle.
    // Track scrolling and UIKit animations without observing private view state.
    TiAnchoredpresentationDimmingTick *target = [TiAnchoredpresentationDimmingTick new];
    target.view = self;
    self.displayLink = [CADisplayLink displayLinkWithTarget:target selector:@selector(tick:)];
    [self.displayLink addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
  }
}
- (void)layoutSubviews
{
  [super layoutSubviews];
  [self updateCutouts];
}
// Derive an affine conversion from public layer coordinates. This preserves
// ordinary translation, scale and rotation rather than rounding a bounding box.
- (CGAffineTransform)transformFromLayer:(CALayer *)layer
{
  CALayer *destination = self.layer.presentationLayer ?: self.layer;
  CGPoint origin = [layer convertPoint:CGPointZero toLayer:destination];
  CGPoint x = [layer convertPoint:CGPointMake(1, 0) toLayer:destination];
  CGPoint y = [layer convertPoint:CGPointMake(0, 1) toLayer:destination];
  return CGAffineTransformMake(x.x-origin.x, x.y-origin.y, y.x-origin.x, y.y-origin.y, origin.x, origin.y);
}
- (UIBezierPath *)roundedPathForLayer:(CALayer *)layer radius:(CGFloat)radius
{
  UIRectCorner corners = 0;
  if (layer.maskedCorners & kCALayerMinXMinYCorner) corners |= UIRectCornerTopLeft;
  if (layer.maskedCorners & kCALayerMaxXMinYCorner) corners |= UIRectCornerTopRight;
  if (layer.maskedCorners & kCALayerMinXMaxYCorner) corners |= UIRectCornerBottomLeft;
  if (layer.maskedCorners & kCALayerMaxXMaxYCorner) corners |= UIRectCornerBottomRight;
  radius = MIN(radius, MIN(layer.bounds.size.width, layer.bounds.size.height) / 2);
  return [UIBezierPath bezierPathWithRoundedRect:layer.bounds byRoundingCorners:corners cornerRadii:CGSizeMake(radius, radius)];
}
- (UIBezierPath *)automaticPathForLayer:(CALayer *)layer
{
  // Titanium uses CAShapeLayer masks for per-corner borderRadius values. A mask
  // is not a sublayer: convert its bounds/anchor/position into its owner's space.
  CALayer *maskLayer = layer.mask;
  if ([maskLayer isKindOfClass:CAShapeLayer.class] && ((CAShapeLayer *)maskLayer).path != nil) {
    CAShapeLayer *mask = (CAShapeLayer *)maskLayer;
    UIBezierPath *path = [UIBezierPath bezierPathWithCGPath:mask.path];
    path.usesEvenOddFillRule = [mask.fillRule isEqualToString:kCAFillRuleEvenOdd];
    CGPoint anchor = CGPointMake(CGRectGetMinX(mask.bounds) + mask.bounds.size.width * mask.anchorPoint.x,
                                CGRectGetMinY(mask.bounds) + mask.bounds.size.height * mask.anchorPoint.y);
    CGAffineTransform transform = CGAffineTransformMakeTranslation(-anchor.x, -anchor.y);
    transform = CGAffineTransformConcat(transform, mask.affineTransform);
    transform = CGAffineTransformConcat(transform, CGAffineTransformMakeTranslation(mask.position.x, mask.position.y));
    [path applyTransform:transform];
    return path;
  }
  return [self roundedPathForLayer:layer radius:layer.cornerRadius];
}
- (UIBezierPath *)explicitPathForExclusion:(TiAnchoredpresentationDimmingExclusion *)exclusion bounds:(CGRect)bounds
{
  bounds = CGRectInset(bounds, -exclusion.padding, -exclusion.padding);
  CGFloat shortest = MIN(bounds.size.width, bounds.size.height);
  if ([exclusion.shape isEqualToString:@"circle"]) {
    CGRect circle = CGRectMake(CGRectGetMidX(bounds)-shortest/2, CGRectGetMidY(bounds)-shortest/2, shortest, shortest);
    return [UIBezierPath bezierPathWithOvalInRect:circle];
  }
  if ([exclusion.shape isEqualToString:@"capsule"]) {
    return [UIBezierPath bezierPathWithRoundedRect:bounds cornerRadius:shortest/2];
  }
  if ([exclusion.shape isEqualToString:@"roundedRect"]) {
    return [UIBezierPath bezierPathWithRoundedRect:bounds cornerRadius:MIN(exclusion.cornerRadius, shortest/2)];
  }
  return nil;
}
- (UIBezierPath *)pathForExclusion:(TiAnchoredpresentationDimmingExclusion *)exclusion layer:(CALayer *)layer
{
  UIBezierPath *path = [self explicitPathForExclusion:exclusion bounds:layer.bounds];
  if (path != nil) return path;
  // UIKit configurations can provide a capsule without setting layer.cornerRadius.
  if (layer.cornerRadius == 0 && layer.mask == nil && [exclusion.view isKindOfClass:UIButton.class]) {
    UIButton *button = (UIButton *)exclusion.view;
    if (button.configuration != nil && button.configuration.cornerStyle == UIButtonConfigurationCornerStyleCapsule) {
      CGRect padded = CGRectInset(layer.bounds, -exclusion.padding, -exclusion.padding);
      return [UIBezierPath bezierPathWithRoundedRect:padded cornerRadius:MIN(padded.size.width, padded.size.height)/2];
    }
  }
  path = [self automaticPathForLayer:layer];
  if (exclusion.padding > 0 && !CGRectIsEmpty(path.bounds)) {
    CGRect bounds = path.bounds;
    [path applyTransform:[self transformFromBounds:bounds toBounds:CGRectInset(bounds, -exclusion.padding, -exclusion.padding)]];
  }
  return path;
}
- (CGAffineTransform)transformFromBounds:(CGRect)source toBounds:(CGRect)destination
{
  CGFloat x = destination.size.width / source.size.width;
  CGFloat y = destination.size.height / source.size.height;
  return CGAffineTransformMake(x, 0, 0, y, destination.origin.x - source.origin.x * x, destination.origin.y - source.origin.y * y);
}
- (void)moveSpotlightTo:(TiAnchoredpresentationDimmingExclusion *)exclusion completion:(void (^)(void))completion
{
  self.previousSpotlightBounds = self.cutouts.firstObject.firstObject.bounds;
  self.spotlightStart = CGRectIsEmpty(self.previousSpotlightBounds) || UIAccessibilityIsReduceMotionEnabled() ? 0 : CACurrentMediaTime();
  self.exclusions = @[exclusion];
  self.spotlightCompletion = completion;
  [self updateCutouts];
}
- (BOOL)hasVisibleCutout
{
  return [self.cutouts indexOfObjectPassingTest:^BOOL(NSArray<UIBezierPath *> *paths, NSUInteger index, BOOL *stop) {
    return !CGRectIsEmpty([self visibleBoundsForPaths:paths]);
  }] != NSNotFound;
}
- (CGRect)visibleBoundsForPaths:(NSArray<UIBezierPath *> *)paths
{
  if (paths.count == 0) return CGRectNull;
  CGRect bounds = self.bounds;
  for (UIBezierPath *path in paths) bounds = CGRectIntersection(bounds, path.bounds);
  return bounds;
}
- (BOOL)cutoutsEqual:(NSArray<NSArray<UIBezierPath *> *> *)cutouts
{
  if (cutouts.count != self.cutouts.count) return NO;
  for (NSUInteger index = 0; index < cutouts.count; index++) {
    NSArray *paths = cutouts[index], *previous = self.cutouts[index];
    if (paths.count != previous.count) return NO;
    for (NSUInteger part = 0; part < paths.count; part++) {
      UIBezierPath *path = paths[part], *old = previous[part];
      if (path.usesEvenOddFillRule != old.usesEvenOddFillRule || !CGPathEqualToPath(path.CGPath, old.CGPath)) return NO;
    }
  }
  return YES;
}
- (void)maskBlurView:(UIVisualEffectView *)blurView
{
  self.maskedBlurView.maskView = nil;
  self.maskedBlurView = blurView;
  self.blurMaskBounds = CGRectNull;
  [self updateCutouts];
}
- (void)updateBlurMask
{
  UIVisualEffectView *blurView = self.maskedBlurView;
  if (blurView == nil) return;
  // Normalize each fill rule before intersecting ancestor clips. Subtract holes
  // individually so overlaps remain transparent, matching drawRect's clear blend.
  CGPathRef remaining = CGPathCreateWithRect(self.bounds, NULL);
  for (NSArray<UIBezierPath *> *paths in self.cutouts) {
    UIBezierPath *first = paths.firstObject;
    CGPathRef hole = CGPathCreateCopyByNormalizing(first.CGPath, first.usesEvenOddFillRule);
    for (NSUInteger index = 1; index < paths.count && hole != NULL; index++) {
      UIBezierPath *clip = paths[index];
      CGPathRef clipPath = CGPathCreateCopyByNormalizing(clip.CGPath, clip.usesEvenOddFillRule);
      CGPathRef clipped = CGPathCreateCopyByIntersectingPath(hole, clipPath, false);
      CGPathRelease(clipPath);
      CGPathRelease(hole);
      hole = clipped;
    }
    if (hole != NULL) {
      CGPathRef next = CGPathCreateCopyBySubtractingPath(remaining, hole, false);
      CGPathRelease(hole);
      if (next != NULL) { CGPathRelease(remaining); remaining = next; }
    }
  }
  UIView *mask = [[UIView alloc] initWithFrame:blurView.bounds];
  CAShapeLayer *shape = [CAShapeLayer layer];
  shape.frame = mask.bounds;
  shape.fillColor = UIColor.whiteColor.CGColor;
  shape.path = remaining;
  CGPathRelease(remaining);
  [mask.layer addSublayer:shape];
  // UIVisualEffectView copies a mask onto its effect views. Reset the public
  // maskView when geometry changes; masking its superview would break the effect.
  blurView.maskView = mask;
  self.blurMaskBounds = blurView.bounds;
}
- (void)updateCutouts
{
  if (self.window == nil) return;
  NSMutableArray *cutouts = [NSMutableArray array];
  for (TiAnchoredpresentationDimmingExclusion *exclusion in self.exclusions) {
    UIView *view = exclusion.view;
    UIView *shapeView = exclusion.shapeView;
    if (view == nil || shapeView == nil || view.window != self.window || shapeView.window != self.window) continue;
    if (view != shapeView && ![view isDescendantOfView:shapeView]) continue;
    BOOL visible = YES;
    for (UIView *ancestor = view; ancestor != nil; ancestor = ancestor.superview) {
      CALayer *layer = ancestor.layer.presentationLayer ?: ancestor.layer;
      if (ancestor.hidden || layer.opacity <= 0.01) { visible = NO; break; }
    }
    if (!visible || CGRectIsEmpty(shapeView.bounds)) continue;
    CALayer *layer = shapeView.layer.presentationLayer ?: shapeView.layer;
    UIBezierPath *path;
    if (exclusion.barItem != nil) {
      CGRect frame = [exclusion.barItem frameInView:self];
      if (CGRectIsEmpty(frame) || CGRectIsInfinite(frame) || !CGRectIntersectsRect(frame, self.bounds)) continue;
      path = [self explicitPathForExclusion:exclusion bounds:frame] ?: [UIBezierPath bezierPathWithRoundedRect:
          CGRectInset(frame, -exclusion.padding, -exclusion.padding) cornerRadius:MIN(frame.size.width, frame.size.height)/2 + exclusion.padding];
    } else {
      path = [self pathForExclusion:exclusion layer:layer];
      [path applyTransform:[self transformFromLayer:layer]];
    }
    NSMutableArray *paths = [NSMutableArray arrayWithObject:path];
    for (UIView *ancestor = shapeView.superview; ancestor != nil; ancestor = ancestor.superview) {
      CALayer *clipLayer = ancestor.layer.presentationLayer ?: ancestor.layer;
      if (ancestor.clipsToBounds || clipLayer.mask != nil) {
        UIBezierPath *clip = [self automaticPathForLayer:clipLayer];
        [clip applyTransform:[self transformFromLayer:clipLayer]];
        [paths addObject:clip];
      }
    }
    [cutouts addObject:paths];
  }
  CGRect spotlightFrame = [self visibleBoundsForPaths:cutouts.firstObject];
  BOOL spotlightMoved = !CGRectEqualToRect(self.spotlightFrame, spotlightFrame);
  self.spotlightFrame = spotlightFrame;
  if (self.spotlightStart != 0 && cutouts.count == 1) {
    CGFloat progress = MIN(1, (CACurrentMediaTime() - self.spotlightStart) / 0.25);
    UIBezierPath *path = [cutouts.firstObject firstObject];
    if (progress >= 1 || CGRectIsEmpty(path.bounds)) {
      self.spotlightStart = 0;
    } else {
      // Keep the dimmer in place and interpolate the hole in window coordinates.
      // Apply the new target's ancestor clipping once the movement finishes.
      CGFloat remaining = pow(1 - progress, 3);
      CGRect target = path.bounds;
      CGRect prior = self.previousSpotlightBounds;
      CGRect current = CGRectMake(target.origin.x + (prior.origin.x - target.origin.x) * remaining,
          target.origin.y + (prior.origin.y - target.origin.y) * remaining,
          target.size.width + (prior.size.width - target.size.width) * remaining,
          target.size.height + (prior.size.height - target.size.height) * remaining);
      [path applyTransform:[self transformFromBounds:target toBounds:current]];
      cutouts[0] = @[path];
    }
  }
  BOOL geometryChanged = ![self cutoutsEqual:cutouts];
  if (geometryChanged) {
    self.cutouts = cutouts;
    [self setNeedsDisplay];
  }
  if (geometryChanged || !CGRectEqualToRect(self.blurMaskBounds, self.maskedBlurView.bounds)) [self updateBlurMask];
  if (spotlightMoved && self.cutoutDidUpdate != nil) self.cutoutDidUpdate();
  if (self.spotlightCompletion != nil && (self.spotlightStart == 0 || CGRectIsEmpty(spotlightFrame))) {
    void (^completion)(void) = self.spotlightCompletion;
    self.spotlightCompletion = nil;
    // Commit the settled cutout before UIKit begins drawing the next popover.
    [self.layer displayIfNeeded];
    dispatch_async(dispatch_get_main_queue(), completion);
  }
}
- (void)drawRect:(CGRect)rect
{
  CGContextRef context = UIGraphicsGetCurrentContext();
  CGContextSetFillColorWithColor(context, [UIColor colorWithWhite:0 alpha:self.dimmingOpacity].CGColor);
  CGContextFillRect(context, self.bounds);
  if (!self.drawsDimmingCutouts) return;
  // Clear each hole separately so overlapping pass-through views remain clear.
  CGContextSetBlendMode(context, kCGBlendModeClear);
  for (NSArray<UIBezierPath *> *paths in self.cutouts) {
    CGContextSaveGState(context);
    for (NSUInteger index = 1; index < paths.count; index++) {
      UIBezierPath *clip = paths[index];
      CGContextAddPath(context, clip.CGPath);
      if (clip.usesEvenOddFillRule) CGContextEOClip(context); else CGContextClip(context);
    }
    UIBezierPath *path = paths.firstObject;
    CGContextAddPath(context, path.CGPath);
    if (path.usesEvenOddFillRule) CGContextEOFillPath(context); else CGContextFillPath(context);
    CGContextRestoreGState(context);
  }
}
- (void)removeOverlay
{
  self.maskedBlurView.maskView = nil;
  self.maskedBlurView = nil;
  self.cutoutDidUpdate = nil;
  self.spotlightCompletion = nil;
  [self.displayLink invalidate];
  self.displayLink = nil;
  [self removeFromSuperview];
}
- (void)dealloc
{
  [_displayLink invalidate];
}
@end
