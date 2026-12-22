// Bakes the temporary city art of TAD v0.13 section 7.1 from artwork already in the repository: buildings are cut out of
// the approved city plate and the map sprites, and the tall backdrop is composed from the plate and the terrain tiles.
// Agent 1 replaces the files at the same paths (issue #598); nothing here is needed at run time.
// Run: node tools/build-city-art.cjs
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');

const root = path.resolve(__dirname, '..');
const art = 'assets/raven_crown/';
const plate = art + 'plates/city-human.png';
const W = 256, H = 192;
// Outlines are in plate pixels times three, traced on the enlarged plate.
const cut = points => ({ src: plate, scale: 3, points });
const BUILDINGS = {
  barracks: cut([15, 225, 75, 158, 78, 150, 92, 150, 95, 168, 210, 178, 212, 148, 236, 148, 238, 180, 328, 186, 330, 170, 346, 170, 384, 232, 374, 245, 374, 318, 412, 328, 430, 345, 428, 382, 330, 388, 92, 384, 88, 345, 60, 318, 14, 312]),
  stables: cut([12, 500, 85, 400, 255, 402, 335, 465, 395, 505, 390, 560, 402, 602, 238, 636, 125, 604, 80, 590, 78, 540, 12, 535]),
  town_hall: cut([1132, 232, 1165, 215, 1240, 157, 1345, 165, 1350, 156, 1370, 156, 1373, 180, 1436, 235, 1430, 300, 1330, 306, 1325, 320, 1190, 322, 1180, 300, 1135, 295]),
  tavern: cut([962, 462, 978, 440, 1022, 420, 1008, 395, 1075, 330, 1133, 335, 1135, 303, 1160, 303, 1162, 332, 1218, 335, 1220, 321, 1255, 321, 1258, 345, 1325, 395, 1360, 403, 1364, 374, 1392, 374, 1394, 403, 1440, 405, 1438, 518, 1270, 545, 1180, 532, 1040, 520, 962, 505]),
  market: cut([412, 488, 408, 430, 412, 415, 470, 385, 510, 385, 505, 365, 565, 300, 600, 305, 640, 290, 700, 290, 735, 345, 735, 380, 770, 405, 770, 455, 690, 465, 560, 472, 550, 484]),
  archery_range: { src: art + 'objects/lodge.png' },
  aerie: { src: art + 'objects/eagle_nest.png' },
  siege_workshop: { src: art + 'objects/forge.png' },
  city_hall: { src: art + 'objects/academy.png' },
  city_walls: { src: art + 'settlements/human-castle-south.png', scale: 1, points: [0, 250, 384, 250, 384, 384, 0, 384] },
};

const page = async (images, job) => {
  const load = async src => { const i = new Image(); i.src = src; await i.decode(); return i; };
  const img = {};
  for (const [k, v] of Object.entries(images)) img[k] = await load(v);
  const canvas = (w, h) => { const c = document.createElement('canvas'); c.width = w; c.height = h; const x = c.getContext('2d'); x.imageSmoothingQuality = 'high'; return [c, x]; };
  // The Orc set keeps the shapes and turns blue slate and cloth into dark red hide.
  const orc = (c, x) => {
    const d = x.getImageData(0, 0, c.width, c.height), p = d.data;
    for (let i = 0; i < p.length; i += 4) {
      const [r, g, b] = [p[i], p[i + 1], p[i + 2]];
      const blue = b - Math.max(r, g * 0.92);
      if (blue > 6) { const m = Math.min(1, blue / 28), l = (r + g + b) / 3; p[i] = r + (l * 1.15 - r) * m; p[i + 1] = g + (l * 0.5 - g) * m; p[i + 2] = b + (l * 0.42 - b) * m; }
    }
    x.putImageData(d, 0, 0);
  };
  if (job.kind === 'building') {
    const s = img[job.src], [c0, x0] = canvas(s.width, s.height);
    const pts = (job.points || []).map(v => v / (job.scale || 1));
    if (pts.length) { x0.filter = 'blur(0.6px)'; x0.beginPath(); for (let i = 0; i < pts.length; i += 2) x0.lineTo(pts[i], pts[i + 1]); x0.fill(); x0.filter = 'none'; x0.globalCompositeOperation = 'source-in'; }
    x0.drawImage(s, 0, 0);
    const p = x0.getImageData(0, 0, s.width, s.height).data; let l = 1e9, t = 1e9, r = 0, b = 0;
    for (let y = 0; y < s.height; y++) for (let x = 0; x < s.width; x++) if (p[(y * s.width + x) * 4 + 3] > 20) { l = Math.min(l, x); r = Math.max(r, x + 1); t = Math.min(t, y); b = Math.max(b, y + 1); }
    const [c, x] = canvas(job.W, job.H), k = Math.min((job.W - 12) / (r - l), (job.H - 18) / (b - t)), w = (r - l) * k, h = (b - t) * k;
    x.filter = 'blur(5px)'; x.fillStyle = 'rgba(18,14,8,.5)'; x.beginPath(); x.ellipse(job.W / 2, job.H - 14, w * 0.46, 9, 0, 0, 7); x.fill(); x.filter = 'none';
    x.drawImage(c0, l, t, r - l, b - t, (job.W - w) / 2, job.H - 8 - h, w, h);
    if (job.orc) orc(c, x);
    return c.toDataURL('image/png');
  }
  const [c, x] = canvas(job.W, job.H), horizon = job.H * 0.2;
  let seed = 7; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
  for (let y = 0; y < job.H; y += 120) for (let k = 0; k < job.W; k += 120) x.drawImage(img['meadow' + (1 + Math.floor(rnd() * 3))], k, y, 121, 121);
  // Large soft patches break the tile rhythm; the dark lower layer sits the buildings on the ground.
  x.globalCompositeOperation = 'multiply'; x.fillStyle = job.orc ? '#b49a7c' : '#c3bf9c'; x.fillRect(0, 0, job.W, job.H);
  for (let i = 0; i < 46; i++) { const g = x.createRadialGradient(0, 0, 0, 0, 0, 1); g.addColorStop(0, i % 2 ? 'rgba(70,64,30,.42)' : 'rgba(150,140,70,.3)'); g.addColorStop(1, 'rgba(120,110,60,0)'); x.save(); x.translate(rnd() * job.W, horizon + rnd() * (job.H - horizon)); x.scale(60 + rnd() * 130, 30 + rnd() * 60); x.fillStyle = g; x.beginPath(); x.arc(0, 0, 1, 0, 7); x.fill(); x.restore(); }
  x.globalCompositeOperation = 'source-over';
  // Worn cobbles cover the town between grassy edges. Stones are drawn, growing towards the viewer.
  const [rc, rx] = canvas(job.W, job.H); rx.filter = 'blur(16px)'; rx.beginPath(); rx.moveTo(job.W * .43, horizon - 20); rx.lineTo(job.W * .57, horizon - 20);
  for (let i = 0; i <= 12; i++) rx.lineTo(job.W * (.86 + rnd() * .1), horizon + 70 + i * (job.H - horizon) / 12);
  for (let i = 12; i >= 0; i--) rx.lineTo(job.W * (.04 + rnd() * .1), horizon + 70 + i * (job.H - horizon) / 12);
  rx.fill(); rx.filter = 'none'; rx.globalCompositeOperation = 'source-in';
  rx.fillStyle = job.orc ? '#54402f' : '#5d5340'; rx.fillRect(0, 0, job.W, job.H); rx.globalCompositeOperation = 'source-atop';
  for (let y = horizon - 24, h = 5; y < job.H; y += h, h = 5 + 8 * (y - horizon) / (job.H - horizon)) for (let sx = -rnd() * 20; sx < job.W;) {
    const w = h * (1.3 + rnd() * .9), l = 128 + rnd() * 46; rx.fillStyle = job.orc ? `rgb(${l * .92},${l * .74},${l * .58})` : `rgb(${l * 1.04},${l * .95},${l * .76})`;
    rx.beginPath(); rx.roundRect(sx + .8, y + (rnd() - .5) * 1.6, w - 1.6, h - 1.5, h * .35); rx.fill(); rx.fillStyle = 'rgba(255,240,205,.13)'; rx.fillRect(sx + 2, y + 1, w - 4, 1.2); sx += w; }
  rx.globalCompositeOperation = 'source-atop'; rx.fillStyle = job.orc ? 'rgba(70,44,28,.5)' : 'rgba(74,62,42,.38)'; rx.fillRect(0, 0, job.W, job.H);
  for (let i = 0; i < 40; i++) { const g = rx.createRadialGradient(0, 0, 0, 0, 0, 1), dark = i % 3; g.addColorStop(0, dark ? 'rgba(48,40,22,.4)' : 'rgba(225,200,150,.3)'); g.addColorStop(1, 'rgba(60,50,30,0)'); rx.save(); rx.translate(rnd() * job.W, horizon + rnd() * (job.H - horizon)); rx.scale(50 + rnd() * 120, 20 + rnd() * 40); rx.fillStyle = g; rx.beginPath(); rx.arc(0, 0, 1, 0, 7); rx.fill(); rx.restore(); }
  x.drawImage(rc, 0, 0);
  // Sky, mountains and the keep come from the approved plate, faded into the hillside.
  const s = img.sky, [sc, sx] = canvas(job.W, job.H), [a, b, w, h] = job.crop, hh = job.W * h / w;
  sx.drawImage(s, a, b, w, h, 0, 0, job.W, hh); sx.globalCompositeOperation = 'destination-in'; const fade = sx.createLinearGradient(0, hh * .74, 0, hh); fade.addColorStop(0, '#000'); fade.addColorStop(1, 'rgba(0,0,0,0)'); sx.fillStyle = fade; sx.fillRect(0, 0, job.W, job.H); x.drawImage(sc, 0, 0);
  for (const v of [.36, .5, .54, .7, .74, .9, .95]) for (const side of [0, 1]) { const z = 62 + v * 50; x.drawImage(img['fir' + (1 + Math.floor(rnd() * 4))], side ? job.W - z * (.45 + rnd() * .2) : -z * (.55 - rnd() * .2), job.H * v - z * .8, z, z); }
  const v = x.createRadialGradient(job.W / 2, job.H * .5, job.W * .35, job.W / 2, job.H * .5, job.H * .75); v.addColorStop(0, 'rgba(10,8,4,0)'); v.addColorStop(1, 'rgba(10,8,4,.5)'); x.fillStyle = v; x.fillRect(0, 0, job.W, job.H);
  return c.toDataURL('image/png');
};

(async () => {
  const uri = file => 'data:image/png;base64,' + fs.readFileSync(path.join(root, file)).toString('base64');
  const browser = await chromium.launch();
  const tab = await browser.newPage();
  const bake = async (out, images, job) => {
    const url = await tab.evaluate(`(${page})(${JSON.stringify(Object.fromEntries(Object.entries(images).map(([k, f]) => [k, uri(f)])))}, ${JSON.stringify(job)})`);
    fs.mkdirSync(path.dirname(path.join(root, out)), { recursive: true });
    fs.writeFileSync(path.join(root, out), Buffer.from(url.split(',')[1], 'base64'));
    console.log(out);
  };
  for (const culture of ['human', 'orc']) {
    for (const [id, spec] of Object.entries(BUILDINGS))
      await bake(`${art}buildings/${id.replace(/_/g, '-')}-${culture}.png`, { [spec.src]: spec.src }, { ...spec, kind: 'building', W, H, orc: culture === 'orc' });
    const terrain = art + 'terrain/';
    await bake(`${art}buildings/backdrop-${culture}.png`, { plate, sky: `${art}plates/city-${culture}.png`, meadow1: terrain + 'meadow-1.png', meadow2: terrain + 'meadow-2.png', meadow3: terrain + 'meadow-3.png',
      fir1: terrain + 'fir-1.png', fir2: terrain + 'fir-2.png', fir3: terrain + 'fir-3.png', fir4: terrain + 'fir-4.png' },
    { kind: 'backdrop', W: 600, H: 892, orc: culture === 'orc', crop: culture === 'orc' ? [225, 0, 230, 86] : [140, 0, 236, 80] });
  }
  await browser.close();
})();
