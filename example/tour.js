// Classic example for ti.anchoredpresentation 1.3.0.
const Anchored = require('ti.anchoredpresentation');
const window = Ti.UI.createWindow({ title: 'Spotlight Tour', backgroundColor: 'systemBackgroundColor' });
const navigation = Ti.UI.createNavigationWindow({ window });
const filters = Ti.UI.createButton({ title: 'Filters' });
const search = Ti.UI.createButton({ title: 'Search places', top: 40, width: 240, height: 44 });
const save = Ti.UI.createButton({ title: 'Saved · 0', bottom: 90, width: 240, height: 44 });
const start = Ti.UI.createButton({ title: 'Start Tour', bottom: 20 });
window.setRightNavButton(filters);
window.add(search);
window.add(save);
window.add(start);

let count = 0;
const tour = Anchored.createTour({
    steps: [
        { sourceView: filters, title: 'Filter places', shape: 'circle' },
        { sourceView: search, title: 'Find a place', shape: 'capsule' },
        { sourceView: save, title: 'Save a place', message: 'Tap Saved to try it.', shape: 'capsule', allowsTargetInteraction: true }
    ]
});
save.addEventListener('click', () => { save.title = 'Saved · ' + (++count); });
start.addEventListener('click', () => tour.start());
navigation.addEventListener('close', () => tour.hide());
navigation.open();
