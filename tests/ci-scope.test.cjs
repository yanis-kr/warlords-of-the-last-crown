const { test } = require('node:test');
const assert = require('node:assert/strict');
const { classify, shouldRunResponsiveMaps } = require('../tools/classify-ci-scope.cjs');
const { spawnSync } = require('node:child_process');
const path = require('node:path');
const fs = require('node:fs');
const { buildGrep, groups } = require('../tools/ci-grep-groups.cjs');

test('fails closed when the change list is missing or empty', () => {
  assert.deepEqual(classify([]), { tier: 'full', groups: ['all'] });
  assert.deepEqual(classify(null), { tier: 'full', groups: ['all'] });
});

test('allows only documentation paths to skip game validation', () => {
  assert.deepEqual(classify(['docs/TAD.md', 'README.md']), { tier: 'docs', groups: [] });
  assert.deepEqual(classify(['CONTRIBUTING.md']), { tier: 'docs', groups: [] });
});

test('runtime, workflow and unknown paths require full validation', () => {
  for (const file of ['scripts/core/game_state.gd', '.github/workflows/ci.yml', 'docs-helper.js', 'tests/new.spec.cjs']) {
    assert.equal(classify([file]).tier, 'full', file);
  }
});

test('mixed documentation and runtime changes require full validation', () => {
  assert.equal(classify(['docs/TAD.md', 'tests/test_runner.gd']).tier, 'full');
});

test('known presentation changes add only the matching extended regression group', () => {
  assert.deepEqual(classify(['scripts/ui/settlement_management.gd']), { tier: 'extended', groups: ['settlement'] });
  assert.deepEqual(classify(['scripts/ui/army_split_panel.gd']).tier, 'full');
  assert.deepEqual(classify(['scripts/ui/battle_report.gd']), { tier: 'extended', groups: ['combat'] });
  assert.deepEqual(classify(['scripts/ui/movement_ring.gd']), { tier: 'extended', groups: ['movement'] });
});

test('responsive map profiles run only for Extended settlement and movement changes', () => {
  assert.equal(shouldRunResponsiveMaps('extended', ['settlement']), true);
  assert.equal(shouldRunResponsiveMaps('extended', ['movement']), true);
  assert.equal(shouldRunResponsiveMaps('extended', ['combat']), false);
  assert.equal(shouldRunResponsiveMaps('extended', ['reports']), false);
  assert.equal(shouldRunResponsiveMaps('full', ['all']), false);
});

test('ambiguous multi-feature and unclassified files fail closed to full', () => {
  assert.equal(classify(['scripts/ui/settlement_management.gd', 'scripts/ui/battle_report.gd']).tier, 'full');
  assert.equal(classify(['scripts/ui/unknown_new_component.gd']).tier, 'full');
  assert.equal(classify(['scripts/ui/main.gd']).tier, 'full');
  assert.equal(classify(['project.godot']).tier, 'full');
});

test('shared UI, layout, touch and browser-test changes run Extended before merge; docs and engine changes do not', () => {
  const { shouldRunExtendedBeforeMerge } = require('../tools/classify-ci-scope.cjs');
  assert.equal(shouldRunExtendedBeforeMerge(['scripts/ui/choice_strip.gd']), true);
  assert.equal(shouldRunExtendedBeforeMerge(['scripts/ui/settlement_management.gd']), true);
  assert.equal(shouldRunExtendedBeforeMerge(['tests/web/helpers/portrait.cjs']), true);
  assert.equal(shouldRunExtendedBeforeMerge(['assets/map-markers/site-lodge.png']), true);
  assert.equal(shouldRunExtendedBeforeMerge(['web/index.html']), true);
  assert.equal(shouldRunExtendedBeforeMerge(['playwright.platforms.config.cjs']), true);
  assert.equal(shouldRunExtendedBeforeMerge(['project.godot']), true);
  assert.equal(shouldRunExtendedBeforeMerge(['scripts/core/game_state.gd']), false);
  assert.equal(shouldRunExtendedBeforeMerge(['docs/TAD.md']), false);
  assert.equal(shouldRunExtendedBeforeMerge([]), false);
});

test('extended group selection is explicit and rejects unknown group names', () => {
  const helper = path.resolve(__dirname, '../tools/ci-grep-groups.cjs');
  const selected = spawnSync(process.execPath, [helper, 'settlement,reports'], { encoding: 'utf8' });
  assert.equal(selected.status, 0);
  assert.equal(selected.stdout, '(?=.*@extended)(?=.*(?:@settlement|@reports))');
  const unknown = spawnSync(process.execPath, [helper, 'not-a-group'], { encoding: 'utf8' });
  assert.notEqual(unknown.status, 0);
  assert.throws(() => buildGrep([]), /At least one Extended group/);
});

test('each Extended classifier group has at least one tagged browser regression', () => {
  const testRoot = path.resolve(__dirname, 'web');
  const titles = fs.readdirSync(testRoot).filter(file => file.endsWith('.spec.cjs'))
    .flatMap(file => [...fs.readFileSync(path.join(testRoot, file), 'utf8').matchAll(/test\(\s*(['"])(.*?)\1/g)]
      .map(match => match[2]));
  for (const [group, tag] of Object.entries(groups)) {
    const expected = titles.filter(title => title.includes('@extended') && title.includes(tag));
    const grep = new RegExp(buildGrep([group]));
    const selected = titles.filter(title => grep.test(title));
    assert.ok(expected.length > 0, `Extended group ${group} must have an explicit tagged regression`);
    assert.deepEqual(selected, expected, `Extended group ${group} must select exactly its tagged cases`);
  }
});
