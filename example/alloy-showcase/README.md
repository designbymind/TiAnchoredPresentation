# Alloy Liquid Glass showcase

A standalone adaptation of the Ti.AnchoredPresentation component from AlloyTestApp. It includes the component's controllers, custom content, layout, semantic light/dark colors, and cleanup. A small launcher lets you close and reopen the showcase.

## Run

Requires iOS 26+, Xcode 26+, Titanium SDK 14.0.0.GA, Alloy, and `ti.anchoredpresentation` 1.3.3 installed in your global Titanium module directory. Download the module ZIP from [GitHub releases](https://github.com/designbymind/TiAnchoredPresentation/releases/tag/iOS-v1.3.3). The example uses the newer SDK's native button-configuration APIs; the module itself still supports SDK 13.4.1.GA+.

From the module repository root:

```sh
alloy compile example/alloy-showcase --config platform=ios,deploytype=development
ti build --project-dir example/alloy-showcase --platform ios --target simulator
```

Choose an iOS 26+ simulator and tap **Open showcase**. For a device build, select your own signing identity and provisioning profile; none are embedded here. Change the sample app identifier in `tiapp.xml` if needed.

## Compare

- **Preview / Actions:** try the navigation bar, floating toolbar, and bottom toolbar. Preview contains custom Alloy content; Actions uses a native action sheet.
- **Avatar / glass button:** request UIKit's zoom transition. The standalone glass selector changes that button's appearance, not the popover material.
- **Use zoom for bar previews:** requests zoom for custom previews from bars. Off leaves UIKit's default; Actions is unaffected.
- **Popover background:** cycle UIKit default, Surface, Blue, and Rose, then tap **Test color popover**. This ordinary-button source requests the system transition independently of the bar-preview zoom switch. Standard arrowed popovers honor `backgroundColor`; morphing Liquid Glass presentations retain their system appearance. Selecting a color still passes the native request to other previews and Actions, but does not force their glass chrome to change. UIKit default resets the request to null.
- **Blur / dimming:** enable either or both before opening. With pass-through enabled, the avatar and Saved counter stay sharp, undimmed, and tappable. Compare automatic cutouts with explicit circle/capsule shapes.
- **Custom content:** save, toggle the reminder, resize, dismiss, and reopen. Back dismisses the active presentation before closing the component.

UIKit owns the material, arrow, shadow, and presentation/dismissal transitions. The color distinction was reproduced on the iOS 27.2 simulator: the ordinary-button arrowed popover displayed the requested color; the navigation-bar morphing glass bubble retained its system material even with a vivid red request. Treat this as presentation-style behavior, not a reason to force `arrowDirections: 0` or change private UIKit views.

## Reuse

Copy these directories into your Alloy app:

- `app/controllers/anchoredpresentation`
- `app/views/anchoredpresentation`
- `app/styles/anchoredpresentation`
- `app/themes/default/styles/ios/anchoredpresentation`

Merge the semantic color entries into your app's catalog and active theme, and select that theme in `app/config.json`. Merge the four utility classes in `app/styles/app.tss` if your app does not already provide equivalents. The example has no PurgeTSS build dependency, font assets, network calls, or other native modules.

Open with `Alloy.createController('anchoredpresentation/index', { onClose: callback })`. The component opens its own NavigationWindow and exposes `close()` for owner-driven cleanup. Colors are scoped to theme TSS and mirrored semantic catalogs; layout stays in base TSS.

See the [compact Alloy example](../alloy/) for a smaller introduction.

The unmodified `DefaultIcon-ios.png` comes from the Alloy starter template under Apache-2.0; see [LICENSE-ALLOY.txt](LICENSE-ALLOY.txt). Alloy compilation installs its normal build plugin locally; generated plugins, resources, and build output are ignored.
