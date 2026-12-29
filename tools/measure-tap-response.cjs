// #594: how long the game itself takes to answer a touch, without screenshots.
//   node tools/measure-tap-response.cjs <folder with index.html and builds/> [runs] [--load=N]
// TILE=x,y picks the map point for the two movement taps, SHOT=file keeps the screen after the first of them.
// The probe reads the game's canvas inside the page, straight after the frame that drew it, and reports the time from
// the browser's touchstart to the end of the first frame that looks different. Emulated iPhone 14 WebKit, never a
// physical iPhone. The time includes reading back any frame before the changed one (readMs each), so it is an upper bound;
// responseMs null or a skipped entry means no answer was seen. --load=N starts N busy processes. Results are printed as JSON.
const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const { spawn } = require('node:child_process');
const { webkit, devices } = require('@playwright/test');

const root = path.resolve(process.argv[2] || 'build/web');
const runs = Number(process.argv[3]) || 3;
const load = Number((process.argv.find(a => a.startsWith('--load=')) || '').split('=')[1]) || 0;
const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json', '.wasm': 'application/wasm' };

function probe() {
  const raf = window.requestAnimationFrame.bind(window);
  const getContext = HTMLCanvasElement.prototype.getContext;
  const p = window.wotlcProbe = { gl: null, watching: false, frames: [], touch: 0, before: null };
  HTMLCanvasElement.prototype.getContext = function (...args) {
    const context = getContext.apply(this, args);
    if (this.id === 'canvas' && context && context.readPixels) p.gl = context;
    return context;
  };
  // One sample per CSS pixel of the frame on screen. Every binding that is changed is put back.
  const read = () => {
    const gl = p.gl, w = gl.drawingBufferWidth, h = gl.drawingBufferHeight, two = !!gl.PIXEL_PACK_BUFFER;
    const target = two ? gl.READ_FRAMEBUFFER : gl.FRAMEBUFFER;
    const bound = gl.getParameter(two ? gl.READ_FRAMEBUFFER_BINDING : gl.FRAMEBUFFER_BINDING);
    const pack = two && gl.getParameter(gl.PIXEL_PACK_BUFFER_BINDING);
    if (!p.raw || p.raw.length !== w * h * 4) p.raw = new Uint8Array(w * h * 4);
    gl.bindFramebuffer(target, null);
    if (two) gl.bindBuffer(gl.PIXEL_PACK_BUFFER, null);
    gl.readPixels(0, 0, w, h, gl.RGBA, gl.UNSIGNED_BYTE, p.raw);
    gl.bindFramebuffer(target, bound);
    if (two) gl.bindBuffer(gl.PIXEL_PACK_BUFFER, pack);
    const step = Math.max(1, Math.round(w / window.innerWidth)), out = [];
    for (let y = 0; y < h; y += step) for (let x = 0; x < w; x += step) { const i = (y * w + x) * 4; out.push(p.raw[i], p.raw[i + 1], p.raw[i + 2]); }
    return Uint8Array.from(out);
  };
  const changed = (a, b) => {
    let n = 0;
    for (let i = 0; i < a.length; i += 3) if (Math.abs(a[i] - b[i]) + Math.abs(a[i + 1] - b[i + 1]) + Math.abs(a[i + 2] - b[i + 2]) > 60) n++;
    return n;
  };
  window.requestAnimationFrame = callback => raf(time => {
    const from = performance.now();
    callback(time);
    const to = performance.now();
    if (!p.watching || !p.gl) return;
    const frame = { from, to };
    if (p.pixels) {
      const now = read();
      if (!p.before) p.before = now;
      frame.changed = changed(p.before, now);
      frame.readMs = performance.now() - to;
    }
    p.frames.push(frame);
  });
  window.addEventListener('touchstart', () => { if (p.watching && !p.touch) p.touch = performance.now(); }, true);
  p.start = pixels => { Object.assign(p, { watching: true, pixels, frames: [], touch: 0, before: null }); };
  p.stop = () => { p.watching = false; return { frames: p.frames, touch: p.touch, origin: performance.timeOrigin }; };
}

const round = n => Math.round(n * 10) / 10;
const quantile = (list, q) => { const s = [...list].sort((a, b) => a - b); return s.length ? round(s[Math.min(s.length - 1, Math.floor(s.length * q))]) : null; };

async function session(browser, url) {
  const context = await browser.newContext({ ...devices['iPhone 14'], viewport: { width: 390, height: 844 } });
  const page = await context.newPage();
  await page.addInitScript(probe);
  await page.goto(url);
  const element = await page.waitForSelector('iframe[title="Game"]');
  const game = await element.contentFrame();
  await page.frameLocator('iframe[title="Game"]').locator('#status').waitFor({ state: 'hidden', timeout: 60000 });
  await page.waitForTimeout(4000);
  const out = { taps: [], skipped: [] };

  const regions = async () => {
    await game.evaluate(() => window.wotlcRefreshTouchRects && window.wotlcRefreshTouchRects());
    await page.waitForTimeout(400);
    return game.evaluate(() => [...document.querySelectorAll('#wotlc-visible-controls button[data-rect]')].filter(b => !b.disabled).map(b => {
      const [x, y, w, h] = b.getAttribute('data-rect').split(',').map(Number);
      return { name: b.getAttribute('aria-label'), x: (x + w / 2) * innerWidth, y: (y + h / 2) * innerHeight, w, h };
    }).filter(c => c.w > 0 && c.h > 0));
  };
  const tap = async (label, [x, y], settle = 1500) => {
    await game.evaluate(() => window.wotlcProbe.start(true));
    await page.waitForTimeout(700); // what moves by itself (water, glints) sets the level a real answer must exceed
    const sent = Date.now();
    await page.touchscreen.tap(x, y);
    const commandMs = Date.now() - sent;
    await page.waitForTimeout(settle);
    const r = await game.evaluate(() => window.wotlcProbe.stop());
    const idle = Math.max(0, ...r.frames.filter(f => f.to < r.touch).map(f => f.changed));
    const after = r.frames.filter(f => r.touch && f.to >= r.touch);
    const first = after.find(f => f.changed >= Math.max(40, idle * 2));
    out.taps.push({
      label, responseMs: first ? round(first.to - r.touch) : null, frame: first ? after.indexOf(first) + 1 : null,
      longestFrameMs: round(Math.max(0, ...after.map(f => f.to - f.from))), readMs: quantile(after.map(f => f.readMs), 0.5),
      deliveryMs: round(r.origin + r.touch - sent), commandMs, idle, pixels: first ? first.changed : Math.max(0, ...after.map(f => f.changed)),
    });
  };
  const tapName = async (label, pattern, settle) => {
    const all = await regions();
    const found = all.find(c => pattern.test(c.name));
    if (found) await tap(label, [found.x, found.y], settle);
    else out.skipped.push({ label, seen: all.map(c => c.name) });
  };

  await tapName('first touch (New Campaign)', /^New Campaign$/);
  await tapName('Start Campaign', /^Start Campaign$/, 3000);
  await tapName('Skip Introduction', /^Skip Introduction$/, 5000);
  await tapName('Hide tips', /^Hide tips$/);
  await tapName('report closes', /^Continue$/);
  await tapName('menu opens', /^Menu$/);
  await tapName('menu closes', /^(Close|Back|Back to map)$/);
  await tapName('city card', /^(?!Manage ).*Capital$/);
  await tapName('city opens', /^Manage .*Capital$/);
  await tapName('Build tab', /^Build tab$/);
  await tapName('city closes', /^(Back to map|Close)$/);
  await tapName('hero card', /^[^·]+ · \d+( !)?$/);
  const tile = process.env.TILE ? process.env.TILE.split(',').map(Number) : [195, 487];
  await tap('move preview', tile);
  if (process.env.SHOT) await page.screenshot({ path: process.env.SHOT });
  await tap('move confirm', tile, 2500);

  // One finger that never rests. Frame times only: nothing is read back, so the figures are the game's own.
  await game.evaluate(() => window.wotlcProbe.start(false));
  await game.evaluate(async () => {
    const canvas = document.querySelector('canvas');
    const send = (type, x, y) => {
      const event = new Event(type, { bubbles: true, cancelable: true });
      Object.defineProperty(event, 'changedTouches', { value: [{ identifier: 1, clientX: x, clientY: y }] });
      canvas.dispatchEvent(event);
    };
    send('touchstart', 195, 480);
    const from = performance.now();
    for (let t = 0; t < 4000; t = performance.now() - from) {
      await new Promise(r => setTimeout(r, 8));
      const phase = (t / 600) % 2, at = phase > 1 ? 2 - phase : phase;
      send('touchmove', 195 + at * 130 - 65, 480 - at * 160);
    }
    send('touchend', 195, 480);
  });
  const pan = (await game.evaluate(() => window.wotlcProbe.stop())).frames;
  const gaps = pan.slice(1).map((f, i) => f.from - pan[i].from), work = pan.map(f => f.to - f.from);
  out.pan = {
    frames: pan.length, gapMedian: quantile(gaps, 0.5), gapP95: quantile(gaps, 0.95), gapMax: quantile(gaps, 1),
    workMedian: quantile(work, 0.5), workP95: quantile(work, 0.95), workMax: quantile(work, 1),
  };

  out.screenshotMs = [];
  for (let i = 0; i < 5; i++) {
    const at = Date.now();
    await page.screenshot();
    out.screenshotMs.push(Date.now() - at);
  }
  await context.close();
  return out;
}

(async () => {
  const { commit } = JSON.parse(fs.readFileSync(path.join(root, 'version.json')));
  const server = http.createServer((req, res) => {
    const name = decodeURIComponent(new URL(req.url, 'http://x').pathname.replace(/^\/game\/?/, '')) || 'index.html';
    const file = path.resolve(root, name);
    if (!file.startsWith(root + path.sep)) { res.writeHead(404).end(); return; }
    fs.readFile(file, (error, data) => {
      if (error) { res.writeHead(404).end(); return; }
      res.setHeader('Content-Type', TYPES[path.extname(file)] || 'application/octet-stream');
      res.end(data);
    });
  });
  await new Promise(done => server.listen(0, '127.0.0.1', done));
  const busy = Array.from({ length: load }, () => spawn(process.execPath, ['-e', 'for(;;);'], { stdio: 'ignore' }));
  let browser;
  try {
    browser = await webkit.launch();
    const results = [];
    for (let i = 0; i < runs; i++) results.push(await session(browser, `http://127.0.0.1:${server.address().port}/game/`));
    console.log(JSON.stringify({ commit, load, results }));
  } finally {
    busy.forEach(child => child.kill());
    if (browser) await browser.close();
    server.close();
  }
})().catch(error => { console.error(error); process.exitCode = 1; });
