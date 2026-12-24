// Checks of the iOS build scripts that need neither a Mac nor Godot. Run: node --test tests/ios-build.test.cjs
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { applySettings, fillPreset, options, shortVersion } = require('../tools/ios/prepare-project.cjs');
const { limitPhoneToPortrait } = require('../tools/ios/finish-xcode-project.cjs');

const root = path.resolve(__dirname, '..');
const read = file => fs.readFileSync(path.join(root, file), 'utf8');

test('an unsigned build needs no settings, and wrong ones are refused', () => {
  assert.deepEqual(options({}), { bundleId: 'com.example.wotlc', teamId: '0000000000', appName: 'Last Crown', buildNumber: '1' });
  assert.equal(options({ IOS_BUILD_NUMBER: '12.1' }).buildNumber, '12.1');
  for (const bad of [{ IOS_BUNDLE_ID: 'nodots' }, { IOS_BUNDLE_ID: 'a.b"c' }, { IOS_TEAM_ID: 'short' }, { IOS_APP_NAME: 'a"b' }, { IOS_BUILD_NUMBER: '1a' }]) {
    assert.throws(() => options(bad));
  }
});

test('settings replace or extend their own section only', () => {
  const text = 'config_version=5\n[application]\nconfig/name="Old"\n[display]\nwindow/handheld/orientation=1\n';
  const result = applySettings(text, { application: { 'config/name': '"New"', added: '1' }, display: { 'window/handheld/orientation': '6' }, rendering: { x: 'true' } });
  assert.match(result, /\[application\]\nadded=1\nconfig\/name="New"\n\[display\]\nwindow\/handheld\/orientation=6\n/);
  assert.match(result, /\[rendering\]\nx=true$/);
  assert.doesNotMatch(result, /Old/);
});

test('the app version comes from project.godot', () => {
  assert.match(shortVersion(read('project.godot')), /^\d+\.\d+/);
  assert.throws(() => shortVersion('config/version="next"'));
});

test('the preset is complete once filled and is separate from the web preset', () => {
  const values = { TEAM_ID: 'ABCDE12345', BUNDLE_ID: 'com.example.wotlc', SHORT_VERSION: '1.2.3', BUILD_NUMBER: '7.1' };
  const preset = fillPreset(read('platform/ios/export_presets.cfg'), values);
  assert.doesNotMatch(preset, /\{\{|^;/m);
  assert.match(preset, /application\/bundle_identifier="com\.example\.wotlc"/);
  assert.match(preset, /application\/version="7\.1"/);
  assert.throws(() => fillPreset('a={{NOPE}}', values));
  assert.doesNotMatch(read('export_presets.cfg'), /platform="iOS"/);
});

test('the iPhone is limited to portrait and the iPad keeps four orientations', () => {
  const four = ['LandscapeLeft', 'LandscapeRight', 'Portrait', 'PortraitUpsideDown'].map(name => `<string>UIInterfaceOrientation${name}</string>`).join('\n');
  const list = (key, items) => `<key>${key}</key>\n<array>\n${items}\n</array>\n`;
  const result = limitPhoneToPortrait(list('UISupportedInterfaceOrientations', four) + list('UISupportedInterfaceOrientations~ipad', four));
  assert.equal(result.match(/<string>/g).length, 5);
  assert.match(result, /<key>UISupportedInterfaceOrientations<\/key>\s*<array>\s*<string>UIInterfaceOrientationPortrait<\/string>\s*<\/array>/);
  assert.throws(() => limitPhoneToPortrait(list('UISupportedInterfaceOrientations', four)));
});

test('the iOS folders cannot enter the web export', () => {
  for (const folder of ['platform/ios', 'tools/ios', 'docs/ios']) assert.ok(fs.existsSync(path.join(root, folder, '.gdignore')), folder);
});
