// v0.11 product acceptance: one continuous small campaign driven through the real UI, with the authoritative state
// (the game's confirmed save) read before and after every meaningful action. Run: npm run test:acceptance
const { test, expect } = require('../helpers/test.cjs');
const H = require('./helpers.cjs');
const { record } = require('./report.cjs');

const names = async s => (await H.visibleControls(s)).map(c => c.name);
const open = async (s, tab) => { await H.openCity(s); await H.openCityTab(s, tab); };

function stepper(s) {
  return async (title, body) => {
    try {
      const out = await test.step(title, body);
      record(s, title, 'pass');
      return out;
    } catch (error) {
      record(s, title, 'fail', String(error.message).split('\n')[0]);
      throw error;
    }
  };
}

test('@acceptance campaign day 1: recruitment, transfer, construction, movement, artifact', async ({ page, request }, testInfo) => {
  const s = await H.start(page, request, testInfo);
  const step = stepper(s);

  const s0 = await step('fresh campaign state', async () => {
    const a = await H.authoritative(s);
    expect(a.day).toBe(1);
    expect(a.gold).toBe(400);
    expect(a.tile).toEqual({ x: 5, y: 5 });
    expect(a.hero.army.troops).toEqual({ spearmen: 8, archers: 8 });
    expect(a.capital.buildings).toEqual(['Tavern', 'Barracks']);
    expect(a.capital.garrison).toEqual({ spearmen: 10 });
    expect(a.hero.equipment).toEqual({});
    await H.shot(s, '01-map-start');
    return a;
  });

  const s1 = await step('recruitment: buy for the visiting army and for the garrison', async () => {
    await open(s, 'Recruitment');
    await H.shot(s, '02-recruitment');
    for (const destination of [/^To Warlord 1 /, /^To garrison /]) {
      await H.touch(s, destination);
      await H.touch(s, /^More Spearmen$/);
      await H.touch(s, /^Recruit Selected$/);
    }
    await H.shot(s, '03-recruited');
    await H.closeCity(s);
    const a = await H.authoritative(s);
    expect(a.gold).toBe(s0.gold - 20);
    expect(a.hero.army.troops.spearmen).toBe(s0.hero.army.troops.spearmen + 1);
    expect(a.capital.garrison.spearmen).toBe(s0.capital.garrison.spearmen + 1);
    expect(a.capital.production.spearmen.reserve).toBe(s0.capital.production.spearmen.reserve - 2);
    return a;
  });

  const s2 = await step('troop transfer: army archer to the garrison, previewed then confirmed', async () => {
    await open(s, 'Troops');
    await H.press(s, 'Transfer troops', { wait: 1200 });
    await H.press(s, 'Archers · 8 (Human 8)', { wait: 1200 }); // choosing a stack previews the move at once
    await H.shot(s, '04-transfer-preview');
    // Slider rendering at its minimum, midpoint and maximum (the presets drive the same slider value).
    for (const [label, preset, amount] of [['max', 'Move all', 8], ['mid', 'Move half', 4], ['min', 'Move one', 1]]) {
      await H.press(s, preset, { wait: 600 });
      await H.shot(s, `04-transfer-slider-${label}`);
      expect((await names(s)).some(n => new RegExp(`^Move ${amount} Archers?$`).test(n)), `slider at ${label} moves ${amount}`).toBe(true);
    }
    expect((await names(s)).some(n => /^Move 1 Archers?$/.test(n)), 'the Move button names the previewed amount').toBe(true);
    await H.press(s, (await names(s)).find(n => /^Move 1 Archers?$/.test(n)), { wait: 1500 });
    await H.shot(s, '05-transfer-confirmed');
    await H.closeCity(s);
    const a = await H.authoritative(s);
    expect(a.hero.army.troops.archers).toBe(s1.hero.army.troops.archers - 1);
    expect(a.capital.garrison.archers).toBe(1);
    expect(a.gold).toBe(s1.gold);
    return a;
  });

  const s3 = await step('construction: tap the Archery Range plot, start construction, treasury and queue change', async () => {
    await H.openCity(s);
    await H.openCityTab(s, 'Troops');
    await H.shot(s, '06-city-first-screen');
    await H.strictTap(s, await H.plotPoint(s, 'Archery Range'), 'Archery Range plot');
    await H.shot(s, '07-archery-selected');
    expect(await names(s)).toContain('Build · 200 gold');
    await H.touch(s, /^Build · 200 gold$/);
    await H.shot(s, '08-construction-started');
    await H.closeCity(s);
    const a = await H.authoritative(s);
    expect(a.gold).toBe(s2.gold - 200);
    expect(a.capital.pending_construction).toMatchObject({ building: 'Archery Range' });
    expect(a.capital.buildings).toEqual(['Tavern', 'Barracks']);
    return a;
  });

  const s4 = await step('touch movement: select hero, preview route, confirm, pick up the relic', async () => {
    const relic = H.tileXY(page, { x: 3, y: 3 });
    await H.shot(s, '08b-map-before-hero-select');
    await H.strictTap(s, s.size.layout.heroCard, 'hero card (select)');
    await H.shot(s, '09-hero-selected');
    await H.strictTap(s, relic, 'relic tile (route preview)');
    await H.shot(s, '10-route-preview');
    await H.strictTap(s, relic, 'relic tile (confirm move)');
    await H.shot(s, '11-relic-prompt');
    await H.expectTouchSize(s, 'artifact pickup', /^Pick up with /);
    await H.touch(s, /^Pick up with Warlord 1$/);
    await page.waitForTimeout(1500);
    const a = await H.authoritative(s);
    expect(a.tile).toEqual({ x: 3, y: 3 });
    expect(Object.values(a.hero.equipment)).toContain('iron_helm');
    expect(a.gold).toBe(s3.gold);
    expect(a.hero.army.troops).toEqual(s3.hero.army.troops);
    await H.shot(s, '12-after-pickup');
    return a;
  });

  await step('hero and army details show the equipped artifact and troops', async () => {
    await H.press(s, 'Warlord 1 · 1', { wait: 900 }); // saving deselects the hero
    await H.press(s, 'Hero and army details', { wait: 1200 });
    await H.shot(s, '13-hero-details');
    const archers = s4.hero.army.troops.archers;
    expect(await names(s)).toEqual(expect.arrayContaining([`Archers · ${archers} (Human ${archers})`, 'Done']));
    await H.press(s, 'Done', { wait: 900 });
  });

  expect(s.errors).toEqual([]);
});

test('@acceptance multi-turn campaign: day progression, income, Tavern hire', async ({ page, request }, testInfo) => {
  const s = await H.start(page, request, testInfo);
  const step = stepper(s);
  let previous = await step('day 1 baseline', async () => {
    const a = await H.authoritative(s);
    expect(a.day).toBe(1);
    expect(a.heroes.length).toBe(1);
    return a;
  });
  // A-3: Message History is empty on a fresh campaign ("No messages yet.") and must list entries once turns have passed.
  const history = async () => {
    await H.press(s, 'Menu', { wait: 900 });
    await H.press(s, 'Journal', { wait: 1500 });
    const shot = await page.screenshot();
    await H.press(s, 'Back', { wait: 900 });
    await H.press(s, 'Close', { wait: 700 });
    return shot;
  };
  const freshHistory = await history();
  for (let round = 1; round <= 2; round += 1) {
    previous = await step(`round ${round}: both players end their turn; the day advances and income is paid`, async () => {
      await H.passTurn(s);
      await H.passTurn(s);
      const a = await H.authoritative(s);
      expect(a.day).toBe(previous.day + 1);
      expect(a.gold).toBe(previous.gold + 200); // 125 basic faction income + 75 for the capital
      expect(a.tile).toEqual(previous.tile);
      expect(a.capital.garrison).toEqual(previous.capital.garrison);
      await H.shot(s, `20-map-day-${a.day}`);
      return a;
    });
  }
  await step('Message History lists entries after turns have passed (A-3)', async () => {
    const later = await history();
    await H.shot(s, '20b-message-history');
    expect(await H.screenDiff(page, freshHistory, later), 'the history must show messages once play has happened').toBeGreaterThan(400);
  });
  const hired = await step('Tavern: hire a hero for 500 gold', async () => {
    await open(s, 'Tavern');
    await H.shot(s, '21-tavern');
    await H.press(s, (await names(s)).find(n => /^Hire .+ · \d+ gold$/.test(n)), { wait: 1500 });
    await H.shot(s, '22-tavern-hired');
    await H.closeCity(s);
    const a = await H.authoritative(s);
    expect(a.gold).toBe(previous.gold - 500);
    expect(a.heroes.length).toBe(2);
    expect(a.mine.tavern.previously_recruited).toBe(true);
    await H.shot(s, '23-map-after-hire');
    return a;
  });
  await step('two more rounds: the new hero persists and income keeps flowing', async () => {
    let state = hired;
    for (let round = 0; round < 2; round += 1) {
      await H.passTurn(s);
      await H.passTurn(s);
      const a = await H.authoritative(s);
      expect(a.day).toBe(state.day + 1);
      expect(a.gold).toBe(state.gold + 200);
      expect(a.heroes.length).toBe(2);
      state = a;
    }
    await H.shot(s, '24-map-day-5');
  });
  expect(s.errors).toEqual([]);
});
