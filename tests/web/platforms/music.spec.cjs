// Background music (#731) in emulated browsers: the audio signal itself is measured, not how it sounds.
// Playwright's WebKit for Windows has no Web Audio; there the game only has to stay playable without music.
const { test, expect } = require('@playwright/test');
const { openGame } = require('../helpers/portrait.cjs');
const { tapControl } = require('../helpers/menu.cjs');

const state = frame => frame.locator('body').evaluate(() => window.wotlcMusic.state());
// The loudest sample of about half a second of the music.
const level = frame => frame.locator('body').evaluate(async () => {
  const { context, output } = window.wotlcMusic;
  if (!context) return 0;
  const meter = window.musicMeter ??= output.connect(new AnalyserNode(context, { fftSize: 2048 }));
  const samples = new Float32Array(2048);
  let most = 0;
  for (let i = 0; i < 12; i++) {
    meter.getFloatTimeDomainData(samples);
    for (const sample of samples) most = Math.max(most, Math.abs(sample));
    await new Promise(done => setTimeout(done, 45));
  }
  return most;
});

test('@platform music starts after a touch, changes for a battle and obeys its setting', async ({ page, request, hasTouch }) => {
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  const mouse = !hasTouch;
  // Every piece that is started, with the part that repeats.
  await page.addInitScript(() => {
    window.startedMusic = [];
    const start = window.AudioBufferSourceNode?.prototype.start;
    if (start) AudioBufferSourceNode.prototype.start = function (...values) {
      if (this.buffer?.duration > 60) window.startedMusic.push([this.loop, +this.loopStart.toFixed(3), +this.loopEnd.toFixed(3), this.loopEnd < this.buffer.duration]);
      return start.apply(this, values);
    };
    // Some browsers answer late that the audio is open. Here all do: turning music off must still fade to silence.
    const resume = window.AudioContext?.prototype.resume;
    if (resume) AudioContext.prototype.resume = function () {
      return resume.call(this).then(() => new Promise(done => setTimeout(done, 400)));
    };
  });
  const started = () => frame.locator('body').evaluate(() => window.startedMusic);
  const MAP = [true, 4, 232, true], BATTLE = [true, 8.58, 68.01, true];
  const frame = await openGame(page, request);
  if (!await frame.locator('body').evaluate(() => 'AudioContext' in window && 'OfflineAudioContext' in window)) {
    await tapControl(page, frame, 'Settings', { mouse });
    await tapControl(page, frame, 'Music: Off', { mouse });
    await tapControl(page, frame, 'Music: On', { mouse });
    expect(errors).toEqual([]);
    test.info().annotations.push({ type: 'not measured', description: 'this browser has no Web Audio' });
    return;
  }
  await expect.poll(async () => (await state(frame)).ready, { timeout: 30000 }).toEqual(['map', 'battle']);
  expect(await state(frame)).toMatchObject({ wanted: 'map', context: 'none', voices: [] });

  await tapControl(page, frame, 'Settings', { mouse });
  await expect.poll(async () => (await state(frame)).context).toBe('running');
  expect((await state(frame)).voices).toEqual(['map']);
  expect(await started()).toEqual([MAP]);
  await expect.poll(() => level(frame), { timeout: 20000 }).toBeGreaterThan(0.005);

  // The game's own tests check which screen asks for which piece; here the pieces themselves.
  await frame.locator('body').evaluate(() => window.wotlcMusic.play('battle'));
  expect((await state(frame)).voices).toEqual(['map', 'battle']);
  await expect.poll(() => level(frame)).toBeGreaterThan(0.02);
  await frame.locator('body').evaluate(() => window.wotlcMusic.play('map'));
  expect(await started()).toEqual([MAP, BATTLE]);  // the map piece goes on, it does not start again
  expect((await state(frame)).voices).toEqual(['map']);

  await tapControl(page, frame, 'Music: Off', { mouse });
  expect(await state(frame)).toMatchObject({ wanted: '', voices: [] });
  await expect.poll(() => level(frame)).toBe(0);
  await tapControl(page, frame, 'Music: On', { mouse });
  await expect.poll(() => level(frame), { timeout: 20000 }).toBeGreaterThan(0.005);

  // Leaving the page and coming back.
  const hide = hidden => frame.locator('body').evaluate((_, value) => {
    Object.defineProperty(document, 'hidden', { configurable: true, get: () => value });
    document.dispatchEvent(new Event('visibilitychange'));
  }, hidden);
  await hide(true);
  await expect.poll(async () => (await state(frame)).context).toBe('suspended');
  await hide(false);
  await expect.poll(async () => (await state(frame)).context).toBe('running');
  // Back at once, before the browser has finished stopping.
  await frame.locator('body').evaluate(() => {
    for (const value of [true, false]) {
      Object.defineProperty(document, 'hidden', { configurable: true, get: () => value });
      document.dispatchEvent(new Event('visibilitychange'));
    }
  });
  await page.waitForTimeout(1500);
  expect((await state(frame)).context).toBe('running');

  // Saved as Off, then On in a new visit: the same tap has to bring the music.
  await tapControl(page, frame, 'Music: Off', { mouse });
  await expect.poll(async () => (await state(frame)).context).toBe('suspended');
  await page.waitForTimeout(1500);  // the setting reaches the browser's storage
  await openGame(page, request);
  await tapControl(page, frame, 'Settings', { mouse });
  expect(await state(frame)).toMatchObject({ wanted: '', ready: [], voices: [] });
  await tapControl(page, frame, 'Music: On', { mouse });
  await expect.poll(() => level(frame), { timeout: 20000 }).toBeGreaterThan(0.005);
  expect(errors).toEqual([]);
});
