# TiAnchoredPresentation

`ti.anchoredpresentation` presents native action sheets and custom-content popovers from Titanium views, buttons, navigation bar buttons, and toolbar items.

Version **1.3.3** adds clear, shape-aware blur cutouts for pass-through views and includes opt-in spotlight tours. The module also ships shape-aware optional screen dimming, pass-through touches, native popover background colors, support for visible anchors beneath undimmed sheets, optional manual scroll-inset control, native zoom, and an iOS 26+ deployment target. Requires Titanium SDK 13.4.1+ and Xcode 26+. UIKit controls the presentation animation, material, arrows, and dismissal. `isMorphingSupported()` returns true on every supported OS; it does not guarantee that every custom source has the same animation.

## Installation

Download the module ZIP from the [GitHub releases](https://github.com/designbymind/TiAnchoredPresentation/releases), install it into your Titanium support directory, and add:

```xml
<modules>
  <module platform="iphone" version="1.3.3">ti.anchoredpresentation</module>
</modules>
```

When upgrading from an earlier version, install 1.3.3 and update the module version in your app. If replacing a development build that already uses 1.3.3, clean and rebuild the app so it links the new native binary.

Set your app's minimum iOS version to 26 or later with `<ios><min-ios-ver>26.0</min-ios-ver></ios>` in `tiapp.xml` (merge into the existing `<ios>` section). See the [Classic example](../example/app.js), [compact Alloy example](../example/alloy/), and [full Alloy showcase](../example/alloy-showcase/).

## Action sheets

```js
const Anchored = require('ti.anchoredpresentation');
const confirmation = Anchored.createActionSheet({
    title: 'Delete recent items?',
    actions: [{ id: 'delete', title: 'Delete all', style: 'destructive' }]
});
confirmation.addEventListener('click', e => {
    if (e.id === 'delete') clearRecentItems();
});
confirmation.show({ sourceView: clearButton });
```

Properties: `title`, `message`, `actions`, `sourceView`, `arrowDirections`, `dismissOnOutsideTap` (default true).

Each action has `title` (required), a unique string `id` (defaults to its index as a string), `style` (`default`, `destructive`, or `cancel`), and `enabled` (default true). Only one cancel action is permitted. UIKit hides the cancel button when presenting an anchored popover; outside dismissal is delivered through `dismiss`.

## Custom content

```js
const content = Ti.UI.createView({ width: Ti.UI.FILL, height: Ti.UI.FILL });
content.add(Ti.UI.createLabel({ text: 'Your own Titanium content' }));
const popover = Anchored.createPopover({ contentView: content, width: 300, height: 240 });
popover.show({ sourceView: infoButton });
popover.setContentSize({ width: 300, height: 320 });
popover.hide();
```

Use a dedicated, unattached view tree as `contentView`. Its children can include buttons, labels, images, scroll views, TableViews, ListViews, and other view proxies. Windows and NavigationWindows are not content views. The root should normally use `Ti.UI.FILL`; its container size is supplied by the popover's numeric `width` and `height` in points (defaults 320 × 240). UIKit may constrain the requested size to available space. UIKit supplies the native background and chrome; opaque content backgrounds can obscure the system material.

Custom content stays in a popover on compact-width iPhone layouts. The proxy forwards Titanium view open/close lifecycle notifications and lays out content as UIKit changes bounds. The same presentation proxy can be shown again after dismissal. Content can be updated through ordinary Titanium APIs; replace `contentView` only while hidden.

## Popover background color

Set `backgroundColor` to color a **standard arrowed popover**, including its arrow. **Morphing Liquid Glass presentations retain their system appearance** and may ignore this request. This option is not a Liquid Glass tint or material selector:

```js
const popover = Anchored.createPopover({
    contentView: tutorialContent,
    width: 300,
    height: 88,
    backgroundColor: '#007AFF'
});
```

Titanium color strings and semantic color names are accepted. Omit the property or set it to `null` to use UIKit's default. The value is converted and applied on each `show()`; change it while hidden. Invalid colors throw `invalid_background_color` before presentation begins.

In Alloy, a color already supplied by TSS can be reused with `backgroundColor: $.content.backgroundColor`. This colors the native popover backdrop rather than the screen dimming overlay, and does not overwrite backgrounds on your content views. Keep content backgrounds transparent, or give them the same color, for a consistent appearance. UIKit still controls the material, opacity, final chrome, and native shadow. In an iOS 27.2 simulator comparison, an ordinary-button standard arrowed popover displayed the requested color, while a navigation-bar morphing glass bubble kept its system appearance even when UIKit received a vivid red color. The distinction is the presentation style, not an instruction to force an arrow direction. Anchored action sheets can receive the same native request, but UIKit owns their glass and action-row styling; a visible color change is not guaranteed. No custom background view or private UIKit chrome modification is used.

Try **Popover background** followed by **Test color popover** in the [Alloy showcase](../example/alloy-showcase/) to compare standard arrowed popovers with the morphing bar previews. The dedicated color test requests the system transition; its content remains transparent.

## Pass-through touches

Set `passthroughViews` to an array of ordinary Titanium views or buttons that should remain interactive while the popover is visible:

```js
const popover = Anchored.createPopover({
    contentView: tutorialContent,
    width: 300,
    height: 88,
    passthroughViews: [aiButton]
});
popover.show({ sourceView: aiButton });
```

Omit the property or use `[]` to keep outside views blocked by the popover. UIKit delivers touches to the listed views; their handlers can explicitly call `hide()` when appropriate. This does not bypass a dimmed sheet or another blocking modal.

The property is read and native views are resolved on every `show()`. Change the list while hidden and supply current proxies when replacing views. Each entry must be a visible view in the source window; detached/hidden views, non-view values, and navigation/toolbar bar items are rejected before presentation. A visible ordinary Button, ImageView, or container View is supported. Passing a container also permits interaction with its descendants. The same configuration is available for anchored action sheets where UIKit presents them as popovers.

## Native presentation from a button, image, or avatar view

```js
const bubble = Anchored.createPopover({
    contentView: profilePreview,
    width: 300,
    height: 240
});
avatar.addEventListener('click', () => bubble.show({ sourceView: avatar }));
```

A toolbar is not required to anchor custom content. `avatar` can be a visible ordinary View or ImageView; ordinary Button proxies also work. Omit `sourceRect` to use the entire source item. Leave `arrowDirections` unset to use UIKit's default (`any`). UIKit chooses the source-specific transition and material; an ordinary image/view is not guaranteed the same morph as a glass bar button.

`arrowDirections: 0` directly requests UIKit's arrowless popover. It is not an animated bubble mode: a standalone UIKit test on iOS 27.0 reproduced an abrupt entrance from an ordinary button, while the standard toolbar item continued animating its separate glass chrome. Use the default arrow setting when native animation is the priority. The module supplies no replacement animator, custom chrome, or glass workaround. The Classic and Alloy examples use the default setting.

## Native zoom transition (iOS 26+)

```js
const bubble = Anchored.createPopover({
    contentView: profilePreview,
    width: 300,
    height: 240,
    transition: 'zoom'
});
bubble.show({ sourceView: avatar });
```

`transition` accepts `'system'` (default) or `'zoom'`. Zoom is supported only for custom-content popovers, not action sheets. The option requests UIKit's `UIViewController.preferredTransition` with a source-view provider for ordinary views/buttons or a source-bar-button-item provider for toolbar/navigation items. It does not install a custom animator, SwiftUI host, content fade, or replacement glass background. Leave arrow directions at their default; zoom is independent of the arrow setting.

For a module that exposes a named native subview, pass `sourceSubview` to `show()` alongside its containing `sourceView`. With Ti.TabBar 1.2.4+, use `popover.show({ sourceView: tabBar, sourceSubview: 'actionButton' })` to use the actual glass button for the popover and both zoom directions. The subview must be attached and visible.

UIKit treats this as a preference and can select a different transition for the presentation context or accessibility settings. An ordinary avatar need not have the same glass appearance as a glass-styled control. Providers re-resolve the current visible source for presentation/dismissal and return nil if it is detached or hidden; UIKit handles its fallback. Keep sources attached for the best result. `dismissOnOutsideTap: false` also prevents the zoom gesture from beginning, while programmatic `hide()` remains available.

Configuration is read at `show()`. Change `transition` while hidden. A live `setSourceView()` updates the anchor and preferred transition; switching source kinds during an active interactive gesture is outside the supported usage. The Classic and Alloy examples request zoom; remove that property to compare the default system presentation.

## Manual scroll insets

`createPopover({ ..., autoAdjustScrollViewInsets: false })` disables UIKit safe-area additions to the content insets of contained UIScrollViews, including TableView/ListView/ScrollView. The default is false: your explicit content insets are used without UIKit safe-area additions. Set true to preserve each view's existing native inset policy. The option is read at show; change it while hidden.

```js
const bubble = Anchored.createPopover({
    contentView: content,
    width: 300,
    height: 360,
    transition: 'zoom',
    autoAdjustScrollViewInsets: false
});
bubble.addEventListener('show', () => {
    table.setContentInsets({ top: 52, bottom: 80, left: 0, right: 0 });
    table.setContentOffset({ x: 0, y: -52 }, { animated: false });
});
```

The `contentInsets` property assignment was also verified on SDK 13.4.1.GA; examples use the documented `setContentInsets()` method.

Titanium's `setContentInsets()` applies to the current native table. Reapply it when presenting reused content, as in the example.

After the content host finishes its first appearance, it refreshes each native TableView once without animation. This invalidates stale grouped-section spacing measured before UIKit established the popover context; it does not add/remove your explicit insets or reset the scroll position. See [first-show TableView regression example](../example/firstShowTable.js).

The module uses UIKit's `contentInsetAdjustmentBehavior = .never`, without changing your contentInset or contentOffset. It applies the policy to scroll views added during layout, and restores their original policy after completed dismissal so reused content is not permanently modified. It does not remove explicit table headers/section padding, layout offsets, your own top inset, or UIKit's normal scrolling/bounds clamping.

At the top, a 52-point top inset intentionally creates 52 points of space in the table's scrolling content. For a header overlay of height 52, position the TableView at top 0 and use that inset to clear the overlay. If the TableView is already positioned below the header, adding another 52-point inset reserves the header space again. See [manual-inset example](../example/manualInsets.js).

## Optional background blur

Set `blurBackground: true` on `createPopover()` or `createActionSheet()` to apply iOS system thin material behind the presentation. The native transition animates the blur in and out, and restores it if dismissal is canceled. The option defaults to false and is read on each `show()`.

The blur covers the presenting app window and automatically leaves `passthroughViews` sharp and visible. Cutouts use the same automatic rounded-shape detection and optional `dimmingCutoutShapes` overrides as dimming, including ancestor clipping and moving views. Despite its name, `dimmingCutoutShapes` now supplies shapes for both backdrop layers. UIKit remains in control of outside taps and pass-through touches.

Dimming is independent: `dimmingExcludesPassthroughViews` still controls whether those views are also undimmed. With blur alone, they remain sharp; with both effects and dimming exclusions enabled, they remain sharp and undimmed. With no pass-through views, blur covers the entire presenting window. These settings do not change the bubble’s own system glass material.

## Optional screen dimming

Dimming is off by default. Enable it for custom-content popovers or anchored action sheets:

```js
const bubble = Anchored.createPopover({
    contentView: content,
    width: 300,
    height: 360,
    transition: 'zoom',
    dimmingEnabled: true,
    dimmingOpacity: 0.35,
    dimmingExcludesPassthroughViews: true,
    passthroughViews: [helpButton]
});
```

`dimmingOpacity` defaults to 0.35 and must be finite and between 0 and 1. `dimmingExcludesPassthroughViews` defaults to false: pass-through views remain tappable but are dimmed. Set it to true to leave their visible bounds clear as well. Opacity 0 disables dimming. Options are read on every `show()`; change them while hidden.

The noninteractive black UIKit overlay covers the presenting app window, including navigation/toolbar areas, below UIKit's presentation. UIKit still owns the bubble, glass, arrows, native system/zoom animation, outside taps, and pass-through touches. The dimmer joins the native transition coordinator and restores its visible state after cancelled dismissal. No separate window, custom presentation animator, or private UIKit view lookup is used. System windows such as the keyboard and notifications are outside its scope.

Clear regions follow pass-through views during scrolling, layout, and animations. Detached/hidden views no longer leave a hole. Automatic cutouts use the Titanium visual wrapper, layer corner radius, individual rounded corners, filled CAShapeLayer masks, and rounded clipping ancestors. UIKit capsule button configurations are recognized. Ordinary 2D transforms are preserved. Arbitrary alpha/image masks, continuous-corner curves, 3D perspective, and image-pixel silhouettes are not reproduced exactly; use an explicit shape when needed. Overlapping cutouts stay clear. Pass-through views must be ordinary visible view proxies in the source window; standard toolbar/navigation items are not supported as exceptions. Avoid passing a full-screen parent unless the entire screen should be clear.

Override individual cutouts with `dimmingCutoutShapes`. Each entry must reference a unique view already in `passthroughViews`:

```js
const bubble = Anchored.createPopover({
    contentView: content,
    width: 300,
    height: 360,
    transition: 'zoom',
    dimmingEnabled: true,
    dimmingOpacity: 0.35,
    dimmingExcludesPassthroughViews: true,
    passthroughViews: [avatar, helpButton, card],
    dimmingCutoutShapes: [
        { view: avatar, shape: 'circle' },
        { view: helpButton, shape: 'capsule' },
        { view: card, shape: 'roundedRect', cornerRadius: 16 }
    ]
});
```

Omit this array (or use `shape: 'auto'`) for automatic detection. A circle is the largest centered circle inside the view's untransformed bounds, rather than an oval filling nonsquare bounds. The view's 2D transform is then applied to the cutout. A capsule fills the bounds with a radius of half the shorter side. `roundedRect` requires a finite, nonnegative `cornerRadius` in points, clamped to half the shorter side. Overrides use the Titanium view's bounds, respect ancestor clipping, and affect only visual dimming; UIKit's pass-through hit areas remain unchanged. They take effect only when dimming and pass-through exclusions are enabled, and are read on each show. Invalid shapes, radii, duplicate overrides, and references outside `passthroughViews` throw before presentation.

See the [Classic dimming example](../example/dimming.js) for automatic versus explicit shapes, overlapping cutouts, moving views, and reopening; the [Alloy example](../example/alloy/) demonstrates a circle override for an avatar. See [release history](https://github.com/designbymind/TiAnchoredPresentation/blob/main/CHANGELOG.md) for changes since the previous public version.

## Spotlight tours

```js
const Anchored = require('ti.anchoredpresentation');
const tour = Anchored.createTour({
    dimmingOpacity: 0.7,
    steps: [
        { sourceView: searchField, title: 'Find a place', message: 'Search by name.', shape: 'capsule' },
        { sourceView: saveButton, title: 'Save a place', allowsTargetInteraction: true }
    ]
});
tour.addEventListener('step', e => Ti.API.info(`Step ${e.index + 1} of ${e.count}`));
tour.addEventListener('dismiss', e => Ti.API.info(e.reason));
tour.start(); // Call after the first target is visible.
```

- `steps` is a nonempty array. Each step has a Titanium `sourceView` and a nonempty `title`. Optional keys are `message`, `sourceSubview` (for a named native subview), `shape` (`auto`, `circle`, `capsule`, or `roundedRect`), `padding` (6 points per side by default), and `cornerRadius` (12 points by default for rounded rectangles).
- `allowsTargetInteraction` defaults to false. Enable it to route taps to that step's ordinary view or custom bar-button view. Standard UIKit navigation and toolbar items support the visual spotlight. Outside taps keep the tour open. Tapping a pass-through target leaves the tour on the current step unless the app calls `next()`.
- Top-level options include `dimmingOpacity` (0.7 by default, range 0–1) and optional `skipTitle`, `nextTitle`, and `finishTitle` strings. UIKit positions the callout above or below the source. The spotlight stays visible between steps. The outgoing callout animates away as the spotlight moves. The next callout opens after the spotlight settles and the outgoing callout has closed. Reduce Motion removes the animation and the pause.
- Call `start()` after the first target has laid out in a visible window. Steps must share a presenting controller. An unavailable first target throws. If a later source is unavailable, the tour dismisses with `targetUnavailable`. Call `hide()` when closing the owning Titanium screen and release the tour and its listeners during controller cleanup.
- `next()` advances or finishes from the final step. `skip()` and `hide()` dismiss with `skipped` and `programmatic`, respectively. An active tour ignores repeated `start()` calls.
- `step` reports `{ index, count }` after each callout finishes opening. `dismiss` reports `{ index, reason }` after cleanup. Possible reasons are `finished`, `skipped`, `programmatic`, `targetUnavailable`, `presenterClosed`, and `presentationFailed`. Indices are zero-based. Call `start()` again to replay from the beginning.

## Shared API

- `show({ sourceView, sourceRect?, animated? })`: show from a visible source. `animated` defaults true. A configured `sourceView` can be used instead. Repeated show calls while visible/transitioning are ignored. A new presentation may start from the dismiss event, after UIKit has detached the prior controller.
- `hide({ animated? })`: dismiss programmatically. Safe while already hidden; a hide during opening waits for presentation completion.
- `setSourceView(view)`: change the source, including while visible, within the same presenting controller. Clears any sub-rectangle anchor.
- `setContentSize({ width, height })`: resize a custom-content popover or configure its next presentation.
- `isMorphingSupported()`: retained module method; always true for supported iOS 26+ deployments.

`sourceView` accepts any visible `TiViewProxy` with a native view. Navigation/toolbar sources preserve an already attached `UIBarButtonItem`. The resolver never creates a bar item for an ordinary view. Views hidden behind another modal controller, detached/recycled views, invisible sources, and non-view objects are rejected. A source in the presenting content beneath a sheet is allowed while the sheet is at or below its configured `largestUndimmedDetentIdentifier` and does not cover the source center. The sheet remains the presentation owner; it is not dismissed or reparented. Keep the source alive and attached through dismissal.

`sourceRect` is optional `{ x, y, width, height }` in the normal source view's coordinates. Omit it to anchor to the full source item. Sub-rectangles are not supported for bar-item sources. `arrowDirections` is a bitmask: none=0, up=1, down=2, left=4, right=8, any=15 (default). UIKit decides the final placement and animation.

Configuration properties are read at `show()`. Use the explicit methods for live size/source changes; direct property changes apply to the next presentation. `dismissOnOutsideTap: false` prevents outside-tap dismissal and adaptive interactive dismissal; provide a close button that calls `hide()`.

Events:

- `show`: presentation completed; `{ sourceKind: 'view' | 'barButtonItem' }`.
- `click`: action sheet selection after dismissal; `{ id, index, title, style, enabled }`. Index refers to the original configured action array.
- `dismiss`: emitted once after cleanup; `{ reason: 'action' | 'cancel' | 'outside' | 'programmatic' | 'error' }`.

Source/content validation errors throw a Titanium exception. This module uses public UIKit APIs, with no custom animator or SwiftUI dependency. Arbitrary destination-window zoom transitions remain in TiZoomTransition.

## Validation

See [validation notes](validation.md) for compile/package results and the device interaction checklist. Compilation alone does not prove the precise morphing appearance for every source type.

## License

MIT. Local TiZoomTransition and ti.popover were studied as bridge/lifecycle references; the implementation uses new Objective-C code and Titanium's generated module scaffold.
