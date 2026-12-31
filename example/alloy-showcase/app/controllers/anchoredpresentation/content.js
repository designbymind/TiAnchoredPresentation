let expanded = false;
let disposed = false;

exports.prepare = function prepare(sourceName, count) {
	if (disposed) return;
	$.source.text = sourceName.toUpperCase();
	exports.setCount(count);
	expanded = false;
	$.details.applyProperties({ visible: false, height: 0, top: 0 });
	$.resize.title = 'Show more details';
};
exports.setCount = function setCount(count) {
	if (!disposed) $.save.title = 'Save plan · ' + count;
};
function changeReminder(event) {
	if (!disposed) $.trigger('feedback', { message: event.value ? 'Reminder enabled' : 'Reminder disabled' });
}
function savePlan() {
	if (!disposed) $.trigger('save');
}
function toggleDetails() {
	if (disposed) return;
	expanded = !expanded;
	$.details.applyProperties({ visible: expanded, height: expanded ? 86 : 0, top: expanded ? 8 : 0 });
	$.resize.title = expanded ? 'Show less' : 'Show more details';
	$.trigger('resize', { width: 320, height: expanded ? 434 : 340 });
}
function requestClose() {
	if (!disposed) $.trigger('requestClose');
}
exports.dispose = function dispose() {
	if (disposed) return;
	disposed = true;
	$.off();
	$.destroy();
};
