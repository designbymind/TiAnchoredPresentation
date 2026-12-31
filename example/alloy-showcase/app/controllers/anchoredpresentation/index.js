const Anchored = require('ti.anchoredpresentation');
const onClose = $.args.onClose;
const content = Alloy.createController('anchoredpresentation/content');
const state = { glass: 0, background: 0, zoom: false, blur: false, dimming: false, passthrough: true, explicitCutouts: false, saves: 0 };
const glassStyles = ['glass', 'prominentGlass', 'clearGlass'];
const glassTitles = ['Regular', 'Prominent', 'Clear'];
const backgroundOptions = [
	{ title: 'UIKit default' },
	{ title: 'Surface', style: 'popoverBackgroundSurface' },
	{ title: 'Blue', style: 'popoverBackgroundBlue' },
	{ title: 'Rose', style: 'popoverBackgroundRose' }
];
let active = null;
let closing = false;
let disposed = false;
let sourceName = '';
const bubble = Anchored.createPopover({ contentView: content.getView(), width: 320, height: 340, transition: 'system' });
const actions = Anchored.createActionSheet({
	title: 'A native anchored action sheet',
	message: 'This uses the same live bar item as its source.',
	actions: [
		{ id: 'save', title: 'Save this plan' },
		{ id: 'share', title: 'Share preview' },
		{ id: 'delete', title: 'Delete sample', style: 'destructive' },
		{ id: 'cancel', title: 'Cancel', style: 'cancel' }
	]
});
$.backButton.image = Ti.UI.iOS.systemImage('chevron.left', { size: 20, weight: 'semibold' });
$.navPreview.image = Ti.UI.iOS.systemImage('sparkles', { size: 20, weight: 'semibold' });
$.navActions.image = Ti.UI.iOS.systemImage('ellipsis', { size: 20, weight: 'semibold' });
$.navPreview.title = '';
$.navActions.title = '';
applyGlass();

function applyGlass() {
	$.glassSource.configuration = Ti.UI.iOS.createButtonConfiguration({
		style: glassStyles[state.glass], title: 'Glass button → zoom',
		image: Ti.UI.iOS.systemImage('sparkles', { size: 18, weight: 'semibold' }), imagePadding: 8
	});
}
function cycleGlass() {
	state.glass = (state.glass + 1) % glassStyles.length;
	$.glassButton.title = 'Standalone glass: ' + glassTitles[state.glass];
	applyGlass();
	report('Standalone button: ' + glassTitles[state.glass] + ' glass.');
}
function cycleBackground() {
	state.background = (state.background + 1) % backgroundOptions.length;
	const selected = backgroundOptions[state.background];
	$.backgroundButton.title = 'Popover background: ' + selected.title;
	report(selected.title + ' requested · try Test color popover.');
}
function changeZoom(event) { state.zoom = event.value; }
function changeBlur(event) { state.blur = event.value; }
function changeDimming(event) { state.dimming = event.value; }
function changePassthrough(event) { state.passthrough = event.value; }
function cycleCutouts() {
	state.explicitCutouts = !state.explicitCutouts;
	$.cutoutButton.title = 'Cutouts: ' + (state.explicitCutouts ? 'Circle + capsule' : 'Automatic');
}
function report(message) { if (!disposed) $.status.text = message; }
function addFavorite() {
	if (disposed || closing) return;
	state.saves++;
	$.favoriteButton.title = 'Saved · ' + state.saves;
	content.setCount(state.saves);
	report('Saved ' + state.saves + (active ? ' · the pass-through view is still interactive.' : ' plans.'));
}
function configureAppearance(proxy) {
	const selected = backgroundOptions[state.background];
	proxy.backgroundColor = selected.style ? $.createStyle({ classes: selected.style }).backgroundColor : null;
	proxy.blurBackground = state.blur;
	proxy.dimmingEnabled = state.dimming;
	proxy.dimmingOpacity = 0.35;
	proxy.dimmingExcludesPassthroughViews = state.passthrough;
	proxy.passthroughViews = state.passthrough ? [$.avatar, $.favoriteButton] : [];
	proxy.dimmingCutoutShapes = state.passthrough && state.explicitCutouts ? [
		{ view: $.avatar, shape: 'circle' },
		{ view: $.favoriteButton, shape: 'capsule' }
	] : [];
}
function showPresentation(proxy, source, name, transitionOverride) {
	if (disposed || closing || active) return;
	sourceName = name;
	if (proxy === bubble) {
		content.prepare(name, state.saves);
		bubble.setContentSize({ width: 320, height: 340 });
		bubble.transition = transitionOverride || (state.zoom ? 'zoom' : 'system');
	}
	configureAppearance(proxy);
	active = proxy;
	try { proxy.show({ sourceView: source }); }
	catch (error) {
		active = null;
		report('Could not open this source. Try again after it is visible.');
		Ti.API.error('[Anchored Presentation] ' + error);
	}
}
function showNavPreview() { showPresentation(bubble, $.navPreview, 'Navigation bar'); }
function showNavActions() { showPresentation(actions, $.navActions, 'Navigation bar actions'); }
function showFloatingPreview() { showPresentation(bubble, $.floatingPreview, 'Floating toolbar'); }
function showFloatingActions() { showPresentation(actions, $.floatingActions, 'Floating toolbar actions'); }
function showBottomPreview() { showPresentation(bubble, $.bottomPreview, 'Bottom toolbar'); }
function showBottomActions() { showPresentation(actions, $.bottomActions, 'Bottom toolbar actions'); }
function showGlassButton() { showPresentation(bubble, $.glassSource, 'Glass button · native zoom', 'zoom'); }
function showAvatar() { showPresentation(bubble, $.avatar, 'Avatar · native zoom', 'zoom'); }
function showColorPreview() { showPresentation(bubble, $.colorPreview, 'Standard color preview', 'system'); }
function onShown(event) {
	report(sourceName + ' · ' + (event.sourceKind === 'barButtonItem' ? 'native bar item' : 'view source') + '.');
}
function onDismissed(event) {
	if (disposed) return;
	active = null;
	if (closing) { $.navigation.close(); return; }
	report(sourceName + ' dismissed · ' + event.reason + '.');
}
function onAction(event) {
	if (disposed || closing) return;
	if (event.id === 'save') addFavorite();
	else report('Selected: ' + event.title);
}
function resizeBubble(event) { if (active === bubble && !disposed && !closing) bubble.setContentSize(event); }
function closeBubble() { if (active === bubble) bubble.hide(); }
function showFeedback(event) { report(event.message); }
function closeComponent() {
	if (closing || disposed) return;
	closing = true;
	// Leave the native presentation first, then close its navigation owner.
	if (active) active.hide({ animated: false });
	else $.navigation.close();
}
function onClosed(event) {
	if (event.source !== $.navigation || disposed) return;
	disposed = true;
	bubble.removeEventListener('show', onShown);
	bubble.removeEventListener('dismiss', onDismissed);
	actions.removeEventListener('show', onShown);
	actions.removeEventListener('dismiss', onDismissed);
	actions.removeEventListener('click', onAction);
	bubble.hide({ animated: false });
	actions.hide({ animated: false });
	active = null;
	content.dispose();
	$.navigation.removeEventListener('close', onClosed);
	$.destroy();
	if (onClose) onClose();
}
bubble.addEventListener('show', onShown);
bubble.addEventListener('dismiss', onDismissed);
actions.addEventListener('show', onShown);
actions.addEventListener('dismiss', onDismissed);
actions.addEventListener('click', onAction);
content.on('save', addFavorite);
content.on('resize', resizeBubble);
content.on('requestClose', closeBubble);
content.on('feedback', showFeedback);
exports.close = closeComponent;
$.navigation.open();
