#import "TiAnchoredpresentationTourProxy.h"
#import "TiAnchoredpresentationDimmingView.h"
#import "TiAnchoredpresentationSource.h"
#import <TitaniumKit/TiUtils.h>
#import <math.h>

@interface TiAnchoredpresentationTourController : UIViewController
@property (nonatomic, strong) UILabel *progressLabel;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *messageLabel;
@property (nonatomic, strong) UIButton *skipButton;
@property (nonatomic, strong) UIButton *nextButton;
@property (nonatomic, strong) UIStackView *stack;
@property (nonatomic, copy) void (^didDisappear)(void);
- (void)updateStep:(NSDictionary *)step index:(NSUInteger)index count:(NSUInteger)count options:(NSDictionary *)options window:(UIWindow *)window;
@end

@implementation TiAnchoredpresentationTourController
- (void)loadView
{
  UIScrollView *scroll = [UIScrollView new];
  scroll.backgroundColor = UIColor.clearColor;
  scroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
  self.view = scroll;

  self.progressLabel = [self labelWithStyle:UIFontTextStyleSubheadline];
  self.progressLabel.textColor = UIColor.secondaryLabelColor;
  self.titleLabel = [self labelWithStyle:UIFontTextStyleHeadline];
  self.titleLabel.accessibilityTraits |= UIAccessibilityTraitHeader;
  self.messageLabel = [self labelWithStyle:UIFontTextStyleBody];
  self.skipButton = [UIButton buttonWithType:UIButtonTypeSystem];
  self.nextButton = [UIButton buttonWithType:UIButtonTypeSystem];

  UIView *spacer = [UIView new];
  [spacer setContentHuggingPriority:UILayoutPriorityDefaultLow forAxis:UILayoutConstraintAxisHorizontal];
  [self.skipButton setContentHuggingPriority:UILayoutPriorityDefaultHigh forAxis:UILayoutConstraintAxisHorizontal];
  [self.nextButton setContentHuggingPriority:UILayoutPriorityDefaultHigh forAxis:UILayoutConstraintAxisHorizontal];
  UIStackView *buttons = [[UIStackView alloc] initWithArrangedSubviews:@[self.skipButton, spacer, self.nextButton]];
  buttons.alignment = UIStackViewAlignmentCenter;
  buttons.spacing = 8;
  self.stack = [[UIStackView alloc] initWithArrangedSubviews:@[self.progressLabel, self.titleLabel, self.messageLabel, buttons]];
  self.stack.axis = UILayoutConstraintAxisVertical;
  self.stack.spacing = 8;
  self.stack.translatesAutoresizingMaskIntoConstraints = NO;
  [scroll addSubview:self.stack];
  [NSLayoutConstraint activateConstraints:@[
    [self.stack.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor constant:20],
    [self.stack.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor constant:-20],
    [self.stack.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor constant:16],
    [self.stack.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-16],
    [self.stack.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-40],
    [self.skipButton.heightAnchor constraintGreaterThanOrEqualToConstant:44],
    [self.nextButton.heightAnchor constraintGreaterThanOrEqualToConstant:44]
  ]];
}
- (UILabel *)labelWithStyle:(UIFontTextStyle)style
{
  UILabel *label = [UILabel new];
  label.font = [UIFont preferredFontForTextStyle:style];
  label.textColor = UIColor.labelColor;
  label.adjustsFontForContentSizeCategory = YES;
  label.numberOfLines = 0;
  return label;
}
- (void)updateStep:(NSDictionary *)step index:(NSUInteger)index count:(NSUInteger)count options:(NSDictionary *)options window:(UIWindow *)window
{
  self.progressLabel.text = [NSString localizedStringWithFormat:NSLocalizedString(@"%lu of %lu", @"Tour progress"), (unsigned long)(index + 1), (unsigned long)count];
  self.titleLabel.text = step[@"title"];
  self.messageLabel.text = step[@"message"];
  self.messageLabel.hidden = self.messageLabel.text.length == 0;
  UIButtonConfiguration *skip = UIButtonConfiguration.plainButtonConfiguration;
  skip.title = options[@"skipTitle"] ?: NSLocalizedString(@"Skip", @"Skip tour");
  skip.baseForegroundColor = UIColor.secondaryLabelColor;
  self.skipButton.configuration = skip;
  UIButtonConfiguration *next = UIButtonConfiguration.prominentGlassButtonConfiguration;
  next.title = index + 1 == count ? (options[@"finishTitle"] ?: NSLocalizedString(@"Finish", @"Finish tour")) :
      (options[@"nextTitle"] ?: NSLocalizedString(@"Next", @"Next tour step"));
  next.cornerStyle = UIButtonConfigurationCornerStyleCapsule;
  self.nextButton.configuration = next;
  CGFloat width = MIN(330, CGRectGetWidth(window.bounds) - 32);
  CGSize fit = [self.stack systemLayoutSizeFittingSize:CGSizeMake(width - 40, UILayoutFittingCompressedSize.height)
      withHorizontalFittingPriority:UILayoutPriorityRequired verticalFittingPriority:UILayoutPriorityFittingSizeLevel];
  self.preferredContentSize = CGSizeMake(width, MIN(ceil(fit.height) + 32, CGRectGetHeight(window.bounds) * 0.58));
  [(UIScrollView *)self.view setContentOffset:CGPointZero animated:NO];
}
- (void)viewDidDisappear:(BOOL)animated
{
  [super viewDidDisappear:animated];
  if (self.didDisappear != nil) self.didDisappear();
}
@end

typedef NS_ENUM(NSUInteger, TiAnchoredTourState) {
  TiAnchoredTourIdle,
  TiAnchoredTourHighlighting,
  TiAnchoredTourOpening,
  TiAnchoredTourActive,
  TiAnchoredTourAdvancing,
  TiAnchoredTourClosing
};

@interface TiAnchoredpresentationTourProxy () <UIPopoverPresentationControllerDelegate>
@property (nonatomic, copy) NSArray<NSDictionary *> *activeSteps;
@property (nonatomic, copy) NSDictionary *buttonTitles;
@property (nonatomic, strong) TiAnchoredpresentationTourController *controller;
@property (nonatomic, strong) TiAnchoredpresentationDimmingView *dimmer;
@property (nonatomic, strong) UIView *anchorView;
@property (nonatomic, weak) UIViewController *presenter;
@property (nonatomic, assign) NSUInteger index;
@property (nonatomic, assign) TiAnchoredTourState state;
@property (nonatomic, assign) BOOL spotlightSettled;
@property (nonatomic, copy) NSString *endReason;
- (void)endWithReason:(NSString *)reason;
- (void)finishController:(TiAnchoredpresentationTourController *)controller;
- (void)finishTour;
- (void)finishAdvanceIfReady;
- (void)showCalloutAfterSpotlightSettles;
- (void)presentHighlightedStep;
@end

@implementation TiAnchoredpresentationTourProxy
- (NSString *)apiName { return @"Ti.AnchoredPresentation.Tour"; }

- (void)fail:(NSString *)reason detail:(NSString *)detail
{
  [self throwException:reason subreason:detail location:CODELOCATION];
}
- (BOOL)isNumber:(id)value inRange:(CGFloat)max
{
  return [value isKindOfClass:NSNumber.class] && isfinite([value doubleValue]) && [value doubleValue] >= 0 && [value doubleValue] <= max;
}
- (NSArray<NSDictionary *> *)validatedSteps
{
  id value = [self valueForUndefinedKey:@"steps"];
  if (![value isKindOfClass:NSArray.class] || [value count] == 0) {
    [self fail:@"invalid_tour_steps" detail:@"createTour requires a nonempty array of steps"];
  }
  NSMutableArray *steps = [NSMutableArray array];
  for (id entry in value) {
    if (![entry isKindOfClass:NSDictionary.class]) {
      [self fail:@"invalid_tour_step" detail:@"Each step must be a dictionary"];
    }
    NSDictionary *step = entry;
    if (![step[@"sourceView"] isKindOfClass:TiViewProxy.class] ||
        ![step[@"title"] isKindOfClass:NSString.class] || [step[@"title"] length] == 0 ||
        (step[@"message"] != nil && ![step[@"message"] isKindOfClass:NSString.class])) {
      [self fail:@"invalid_tour_step" detail:@"Each step requires a Titanium sourceView and a nonempty title; message is optional text"];
    }
    id identifier = step[@"sourceSubview"];
    if (identifier != nil && (![identifier isKindOfClass:NSString.class] || [identifier length] == 0)) {
      [self fail:@"invalid_tour_step" detail:@"sourceSubview must be a nonempty native subview identifier"];
    }
    id shape = step[@"shape"] ?: @"auto";
    if (![@[@"auto", @"circle", @"capsule", @"roundedRect"] containsObject:shape] ||
        ![self isNumber:step[@"padding"] ?: @6 inRange:1000] ||
        ![self isNumber:step[@"cornerRadius"] ?: @12 inRange:1000] ||
        (step[@"allowsTargetInteraction"] != nil && ![step[@"allowsTargetInteraction"] isKindOfClass:NSNumber.class])) {
      [self fail:@"invalid_tour_step" detail:@"Use auto, circle, capsule, or roundedRect; padding and radius must be 0–1000 points and interaction must be a boolean"];
    }
    [steps addObject:[step copy]];
  }
  return steps;
}
- (NSDictionary *)validatedButtonTitles
{
  NSMutableDictionary *titles = [NSMutableDictionary dictionary];
  for (NSString *key in @[@"skipTitle", @"nextTitle", @"finishTitle"]) {
    id title = [self valueForUndefinedKey:key];
    if (title == nil) continue;
    if (![title isKindOfClass:NSString.class] || [title length] == 0) {
      [self fail:@"invalid_tour_button_title" detail:@"Tour button titles must be nonempty strings"];
    }
    titles[key] = title;
  }
  return titles;
}
- (TiAnchoredpresentationSource *)sourceForStep:(NSDictionary *)step
{
  TiAnchoredpresentationSource *source = [TiAnchoredpresentationSource resolve:step[@"sourceView"]
      subview:step[@"sourceSubview"] excluding:self.controller];
  if (source == nil || (self.presenter != nil && source.presenter != self.presenter)) return nil;
  UIWindow *window = source.presenter.view.window;
  CGRect frame = source.item != nil ? [source.item frameInView:window] : [source.view convertRect:source.view.bounds toView:window];
  if (CGRectIsEmpty(frame) || CGRectIsInfinite(frame) || !CGRectIntersectsRect(frame, window.bounds)) return nil;
  if (source.item != nil && [step[@"allowsTargetInteraction"] boolValue] && source.item.customView.window != window) return nil;
  return source;
}
- (TiAnchoredpresentationDimmingExclusion *)cutoutForSource:(TiAnchoredpresentationSource *)source step:(NSDictionary *)step
{
  TiAnchoredpresentationDimmingExclusion *cutout = [TiAnchoredpresentationDimmingExclusion new];
  cutout.barItem = source.item;
  cutout.view = source.item != nil ? source.bar : [source nativeSourceView];
  cutout.shapeView = source.item != nil ? source.bar : source.view;
  cutout.shape = step[@"shape"] ?: @"auto";
  cutout.padding = [step[@"padding"] ?: @6 doubleValue];
  cutout.cornerRadius = [step[@"cornerRadius"] ?: @12 doubleValue];
  return cutout;
}
- (void)configureController:(TiAnchoredpresentationTourController *)controller source:(TiAnchoredpresentationSource *)source
{
  NSDictionary *step = self.activeSteps[self.index];
  [controller updateStep:step index:self.index count:self.activeSteps.count options:self.buttonTitles window:source.presenter.view.window];
  UIPopoverPresentationController *popover = controller.popoverPresentationController;
  // A UIKit source item is replaced by the native popover on iOS 26+.
  // Anchor to the spotlight rectangle so the real control stays visible.
  popover.sourceView = self.anchorView;
  popover.sourceRect = CGRectNull;
  popover.canOverlapSourceViewRect = NO;
  popover.passthroughViews = [step[@"allowsTargetInteraction"] boolValue] ?
      @[source.item != nil ? source.item.customView : [source nativeSourceView]] : nil;
}
- (void)emitStep
{
  UIAccessibilityPostNotification(UIAccessibilityLayoutChangedNotification, self.controller.titleLabel);
  if ([self _hasListeners:@"step"]) {
    [self fireEvent:@"step" withObject:@{@"index": @(self.index), @"count": @(self.activeSteps.count)}];
  }
}
- (void)start:(id)args
{
  ENSURE_UI_THREAD(start, args);
  if (self.state != TiAnchoredTourIdle) return;
  NSArray *steps = [self validatedSteps];
  NSDictionary *titles = [self validatedButtonTitles];
  id opacity = [self valueForUndefinedKey:@"dimmingOpacity"] ?: @0.7;
  if (![self isNumber:opacity inRange:1]) {
    [self fail:@"invalid_tour_opacity" detail:@"dimmingOpacity must be a number between 0 and 1"];
  }
  TiAnchoredpresentationSource *source = [self sourceForStep:steps[0]];
  if (source == nil) [self fail:@"tour_source_unavailable" detail:@"The first source must be visible; standard bar items support highlighting only"];

  UIWindow *window = source.presenter.view.window;
  TiAnchoredpresentationDimmingView *dimmer = [[TiAnchoredpresentationDimmingView alloc] initWithWindow:window
      opacity:[opacity doubleValue] exclusions:@[[self cutoutForSource:source step:steps[0]]]];
  BOOL animated = !UIAccessibilityIsReduceMotionEnabled();
  dimmer.alpha = animated ? 0 : 1;
  [window addSubview:dimmer];
  if (![dimmer hasVisibleCutout]) {
    [dimmer removeOverlay];
    [self fail:@"tour_source_unavailable" detail:@"The first source is clipped or outside the app window"];
  }

  self.dimmer = dimmer;
  self.anchorView = [[UIView alloc] initWithFrame:dimmer.spotlightFrame];
  self.anchorView.userInteractionEnabled = NO;
  self.anchorView.accessibilityElementsHidden = YES;
  [dimmer addSubview:self.anchorView];
  self.presenter = source.presenter;
  self.activeSteps = steps;
  self.buttonTitles = titles;
  self.index = 0;
  self.state = TiAnchoredTourHighlighting;
  dimmer.userInteractionEnabled = YES;
  [self rememberSelf];

  __weak __typeof__(self) weakSelf = self;
  dimmer.cutoutDidUpdate = ^{
    __typeof__(self) strongSelf = weakSelf;
    CGRect frame = strongSelf.dimmer.spotlightFrame;
    if (CGRectIsEmpty(frame)) [strongSelf endWithReason:@"targetUnavailable"];
    else if (strongSelf.state != TiAnchoredTourAdvancing) {
      strongSelf.anchorView.frame = frame;
      [strongSelf.controller.popoverPresentationController.containerView setNeedsLayout];
    }
  };
  if (animated) {
    [UIView animateWithDuration:0.25 animations:^{ dimmer.alpha = 1; } completion:^(BOOL finished) {
      __typeof__(self) strongSelf = weakSelf;
      if (strongSelf.dimmer == dimmer) [strongSelf showCalloutAfterSpotlightSettles];
    }];
  } else {
    [self presentHighlightedStep];
  }
}
- (void)showCalloutAfterSpotlightSettles
{
  if (self.state != TiAnchoredTourHighlighting) return;
  if (UIAccessibilityIsReduceMotionEnabled()) {
    [self presentHighlightedStep];
    return;
  }

  // Leave a brief beat for the target to read clearly before showing its callout.
  __weak __typeof__(self) weakSelf = self;
  __weak TiAnchoredpresentationDimmingView *dimmer = self.dimmer;
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 180 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{
    __typeof__(self) strongSelf = weakSelf;
    if (strongSelf.dimmer == dimmer) [strongSelf presentHighlightedStep];
  });
}
- (void)presentHighlightedStep
{
  if (self.state != TiAnchoredTourHighlighting) return;
  TiAnchoredpresentationSource *source = [self sourceForStep:self.activeSteps[self.index]];
  if (source == nil || source.presenter.view.window != self.dimmer.window || CGRectIsEmpty(self.dimmer.spotlightFrame)) {
    [self endWithReason:@"targetUnavailable"];
    return;
  }

  TiAnchoredpresentationTourController *controller = [TiAnchoredpresentationTourController new];
  controller.modalPresentationStyle = UIModalPresentationPopover;
  controller.modalInPresentation = YES;
  controller.popoverPresentationController.delegate = self;
  controller.popoverPresentationController.permittedArrowDirections = UIPopoverArrowDirectionUp | UIPopoverArrowDirectionDown;
  (void)controller.view;
  [controller.skipButton addTarget:self action:@selector(skip:) forControlEvents:UIControlEventTouchUpInside];
  [controller.nextButton addTarget:self action:@selector(next:) forControlEvents:UIControlEventTouchUpInside];

  self.controller = controller;
  self.state = TiAnchoredTourOpening;
  self.dimmer.userInteractionEnabled = NO;
  __weak __typeof__(self) weakSelf = self;
  __weak TiAnchoredpresentationTourController *weakController = controller;
  controller.didDisappear = ^{
    dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf finishController:weakController]; });
  };
  @try {
    [self configureController:controller source:source];
    [source.presenter presentViewController:controller animated:!UIAccessibilityIsReduceMotionEnabled() completion:^{
      __typeof__(self) strongSelf = weakSelf;
      if (strongSelf.controller != controller || strongSelf.state != TiAnchoredTourOpening) return;
      strongSelf.state = TiAnchoredTourActive;
      if (strongSelf.endReason != nil) [strongSelf endWithReason:strongSelf.endReason];
      else [strongSelf emitStep];
    }];
    if (controller.presentingViewController == nil) {
      self.endReason = self.endReason ?: @"presentationFailed";
      [self finishController:controller];
    }
  } @catch (NSException *exception) {
    self.endReason = self.endReason ?: @"presentationFailed";
    if (controller.presentingViewController == nil) [self finishController:controller];
    else {
      self.state = TiAnchoredTourActive;
      [self endWithReason:self.endReason];
    }
  }
}
- (void)advanceTour
{
  if (self.state != TiAnchoredTourActive) return;
  NSUInteger index = self.index + 1;
  if (index == self.activeSteps.count) {
    [self endWithReason:@"finished"];
    return;
  }
  NSDictionary *step = self.activeSteps[index];
  TiAnchoredpresentationSource *source = [self sourceForStep:step];
  if (source == nil) {
    [self endWithReason:@"targetUnavailable"];
    return;
  }

  self.index = index;
  self.state = TiAnchoredTourAdvancing;
  self.spotlightSettled = NO;
  self.dimmer.userInteractionEnabled = YES;
  self.controller.popoverPresentationController.passthroughViews = nil;
  // Leave the outgoing anchor in place while UIKit dismisses its callout.
  // The dimmer moves independently on the same run-loop turn.
  [self dismissCalloutAnimated:!UIAccessibilityIsReduceMotionEnabled()];
  TiAnchoredpresentationDimmingView *dimmer = self.dimmer;
  __weak __typeof__(self) weakSelf = self;
  __weak TiAnchoredpresentationDimmingView *weakDimmer = dimmer;
  [dimmer moveSpotlightTo:[self cutoutForSource:source step:step] completion:^{
    __typeof__(self) strongSelf = weakSelf;
    if (strongSelf.dimmer != weakDimmer || strongSelf.state != TiAnchoredTourAdvancing) return;
    strongSelf.spotlightSettled = YES;
    [strongSelf finishAdvanceIfReady];
  }];
}
- (void)finishAdvanceIfReady
{
  if (self.state != TiAnchoredTourAdvancing || self.controller != nil) return;
  if (self.endReason != nil) {
    [self finishTour];
    return;
  }
  if (!self.spotlightSettled) return;

  self.anchorView.frame = self.dimmer.spotlightFrame;
  self.state = TiAnchoredTourHighlighting;
  [self showCalloutAfterSpotlightSettles];
}
- (void)next:(id)args
{
  ENSURE_UI_THREAD(next, args);
  [self advanceTour];
}
- (void)skip:(id)args
{
  ENSURE_UI_THREAD(skip, args);
  [self endWithReason:@"skipped"];
}
- (void)hide:(id)args
{
  ENSURE_UI_THREAD(hide, args);
  [self endWithReason:@"programmatic"];
}
- (void)endWithReason:(NSString *)reason
{
  if (self.state == TiAnchoredTourIdle || self.state == TiAnchoredTourClosing) return;
  if (self.endReason == nil) self.endReason = reason;
  if (self.state == TiAnchoredTourOpening) return;
  if (self.state == TiAnchoredTourAdvancing) {
    [self finishAdvanceIfReady];
    return;
  }
  self.state = TiAnchoredTourClosing;
  if (self.controller == nil) {
    [self finishTour];
    return;
  }

  BOOL animated = !UIAccessibilityIsReduceMotionEnabled();
  [self dismissCalloutAnimated:animated];
  if (animated) {
    TiAnchoredpresentationDimmingView *dimmer = self.dimmer;
    [UIView animateWithDuration:0.22 animations:^{ dimmer.alpha = 0; }];
  }
}
- (void)dismissCalloutAnimated:(BOOL)animated
{
  TiAnchoredpresentationTourController *controller = self.controller;
  __weak __typeof__(self) weakSelf = self;
  // UIKit may still be unwinding from the button or presentation callback.
  dispatch_async(dispatch_get_main_queue(), ^{
    __typeof__(self) strongSelf = weakSelf;
    if (strongSelf.controller != controller) return;
    if (controller.presentingViewController == nil) {
      [strongSelf finishController:controller];
      return;
    }
    [controller dismissViewControllerAnimated:animated completion:^{ [weakSelf finishController:controller]; }];
  });
}
- (void)finishController:(TiAnchoredpresentationTourController *)controller
{
  if (controller == nil || self.controller != controller || controller.viewIfLoaded.window != nil ||
      controller.presentingViewController != nil || controller.isBeingPresented || controller.isBeingDismissed) return;
  controller.didDisappear = nil;
  controller.popoverPresentationController.delegate = nil;
  self.controller = nil;
  if (self.state == TiAnchoredTourAdvancing) [self finishAdvanceIfReady];
  else [self finishTour];
}
- (void)finishTour
{
  __attribute__((objc_precise_lifetime)) __typeof__(self) keepAlive = self;
  (void)keepAlive;
  NSDictionary *event = @{@"reason": self.endReason ?: @"presenterClosed", @"index": @(self.index)};
  [self.dimmer removeOverlay];
  self.dimmer = nil;
  self.anchorView = nil;
  self.presenter = nil;
  self.activeSteps = nil;
  self.buttonTitles = nil;
  self.endReason = nil;
  self.state = TiAnchoredTourIdle;
  [self forgetSelf];
  if ([self _hasListeners:@"dismiss"]) [self fireEvent:@"dismiss" withObject:event];
}
- (UIModalPresentationStyle)adaptivePresentationStyleForPresentationController:(UIPresentationController *)controller
{
  return UIModalPresentationNone;
}
- (UIModalPresentationStyle)adaptivePresentationStyleForPresentationController:(UIPresentationController *)controller traitCollection:(UITraitCollection *)traits
{
  return UIModalPresentationNone;
}
- (BOOL)popoverPresentationControllerShouldDismissPopover:(UIPopoverPresentationController *)controller
{
  return NO;
}
- (BOOL)presentationControllerShouldDismiss:(UIPresentationController *)controller
{
  return NO;
}
@end
