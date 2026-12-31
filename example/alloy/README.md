Copy controllers/, views/, and styles/ into a new iOS Alloy app. Add ti.anchoredpresentation 1.3.3 to tiapp.xml and set the minimum iOS version to 26+. The custom content lives in a separate controller and uses Backbone events for resize/close requests.

Try the navigation buttons, toolbar button, normal button, and card. Dismiss by tapping outside and by using Close. Reopen and resize repeatedly. Test both iPhone and iPad on iOS 26/27; exact animation and accessibility behavior need runtime validation.

The popover requests `transition: 'zoom'`. Remove that property to compare UIKit's default. Install 1.3.3 and update the app module version.

The popover also sets `backgroundColor` for its native backdrop. The avatar example sets `passthroughViews: [$.avatar]`, allowing that avatar to receive taps while the popover is visible; the normal-button example clears the list. Both options are read at show time. See the main README for supported views and UIKit rendering behavior.

The avatar example blurs and dims the screen while leaving a clear circular cutout around the pass-through avatar. The other popovers use `blurBackground: true`. Watch the blur clear as the popover closes.

Version 1.3.3 automatically detects rounded Titanium wrappers; the avatar example additionally demonstrates an explicit circle in `dimmingCutoutShapes`. Clear overrides when changing `passthroughViews`.

`backgroundColor` applies to standard arrowed popovers. Morphing Liquid Glass presentations keep their system appearance, so the zoom example may not visibly change color. For a dedicated color comparison and the full AlloyTestApp component, use the [Alloy showcase](../alloy-showcase/).
