// MapLibre 6 cannot find its worker in a bundled build unless it is told the URL.
import workerUrl from 'maplibre-gl/dist/maplibre-gl-worker.mjs?worker&url';

// OpenFreeMap: open data (OpenStreetMap) and open-source tiles, no API key.
const STYLE = 'https://tiles.openfreemap.org/styles/positron';

const ACCENT = '#14382e';
const DANGER = '#9b2c1f';

function bounds(maplibregl, geometry) {
    const b = new maplibregl.LngLatBounds();
    const rings = geometry.type === 'MultiPolygon' ? geometry.coordinates.flat() : geometry.coordinates;
    rings.forEach((ring) => ring.forEach((pt) => b.extend(pt)));
    return b;
}

function marker(maplibregl, map, point, color) {
    const el = document.createElement('div');
    el.style.cssText = `width:16px;height:16px;border-radius:50%;background:${color};border:3px solid #ffffff;box-shadow:0 0 0 1px ${color}`;
    const popup = point.label ? new maplibregl.Popup({ offset: 12 }).setText(point.label) : null;
    return new maplibregl.Marker({ element: el }).setLngLat([point.lng, point.lat]).setPopup(popup).addTo(map);
}

// <div data-map='{"boundary":{...},"points":[{lat,lng,label,kind}],"pick":"#lat,#lng"}'>
const mapEls = document.querySelectorAll('[data-map]');
// Map library is only downloaded on pages that show a map.
if (mapEls.length) import('maplibre-gl').then((maplibregl) => {
    maplibregl.setWorkerUrl(workerUrl);
    mapEls.forEach((el) => initMap(maplibregl, el));
});

function initMap(maplibregl, el) {
    const cfg = JSON.parse(el.dataset.map);
    const map = new maplibregl.Map({ container: el, style: STYLE, attributionControl: { compact: false } });
    map.addControl(new maplibregl.NavigationControl({ showCompass: false }));

    if (cfg.boundary) {
        map.fitBounds(bounds(maplibregl, cfg.boundary), { padding: 24, duration: 0 });
        map.on('load', () => {
            map.addSource('region', { type: 'geojson', data: { type: 'Feature', geometry: cfg.boundary } });
            map.addLayer({ id: 'region-fill', type: 'fill', source: 'region', paint: { 'fill-color': ACCENT, 'fill-opacity': 0.06 } });
            map.addLayer({ id: 'region-line', type: 'line', source: 'region', paint: { 'line-color': ACCENT, 'line-width': 2, 'line-dasharray': [3, 2] } });
        });
    }
    (cfg.points || []).forEach((p) => marker(maplibregl, map, p, p.kind === 'help' ? DANGER : ACCENT));

    if (cfg.pick) {
        const [lat, lng] = cfg.pick.split(',').map((s) => document.querySelector(s));
        let picked = lat.value && lng.value ? marker(maplibregl, map, { lat: +lat.value, lng: +lng.value }, ACCENT) : null;
        map.getCanvas().style.cursor = 'crosshair';
        map.on('click', (e) => {
            lat.value = e.lngLat.lat.toFixed(6);
            lng.value = e.lngLat.lng.toFixed(6);
            picked?.remove();
            picked = marker(maplibregl, map, { lat: e.lngLat.lat, lng: e.lngLat.lng }, ACCENT);
        });
    }
}

// Phones: the panel menu scrolls sideways; keep the current page visible.
document.querySelector('nav [aria-current]')?.scrollIntoView({ inline: 'center', block: 'nearest' });

// Confirm destructive actions (forms carry data-confirm).
document.addEventListener('submit', (e) => {
    const msg = e.target.dataset.confirm;
    if (msg && !window.confirm(msg)) e.preventDefault();
});
