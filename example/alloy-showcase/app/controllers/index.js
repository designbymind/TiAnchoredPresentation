let showcase = null;
let disposed = false;

function openShowcase() {
    if (disposed || showcase) return;
    showcase = Alloy.createController('anchoredpresentation/index', {
        onClose: function () { showcase = null; }
    });
}
function onClosed() {
    if (disposed) return;
    disposed = true;
    if (showcase) { showcase.close(); showcase = null; }
    $.index.removeEventListener('close', onClosed);
    $.destroy();
}
$.index.addEventListener('close', onClosed);
$.index.open();
