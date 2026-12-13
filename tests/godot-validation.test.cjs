const { test } = require('node:test');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const path = require('node:path');
const fs = require('node:fs');
const os = require('node:os');
const checker = path.resolve(__dirname, '../tools/run-godot-checked.cjs');

function run(script) {
  return spawnSync(process.execPath, [checker, process.execPath, '-e', script], { encoding: 'utf8' });
}

test('passes clean output and preserves both streams', () => {
  const result = run("console.log('PASS: expected error handling'); console.error('WARNING: example')");
  assert.equal(result.status, 0);
  assert.match(result.stdout, /PASS: expected error handling/);
  assert.match(result.stderr, /WARNING: example/);
});

test('fails even when a script error is split across writes and Godot exits zero', () => {
  const result = run("process.stderr.write('SCRIPT ER'); setTimeout(() => process.stderr.write('ROR: bad script\\n'), 10)");
  assert.equal(result.status, 1);
  assert.match(result.stderr, /SCRIPT ERROR: bad script/);
  assert.match(result.stderr, /validation failed/);
});

test('fails on an engine error without a trailing newline', () => {
  const result = run("process.stdout.write('ERROR: could not load script')");
  assert.equal(result.status, 1);
});

test('detects colored errors after carriage-return progress output', () => {
  const result = run("process.stdout.write('loading 50%\\r\\u001b[31mERROR:\\u001b[0m broken\\n')");
  assert.equal(result.status, 1);
});

test('preserves a nonzero child exit', () => {
  const result = run('process.exit(7)');
  assert.equal(result.status, 7);
});

test('fails when the child terminates by signal', { skip: process.platform === 'win32' }, () => {
  const result = run("process.kill(process.pid, 'SIGTERM')");
  assert.equal(result.status, 1);
});

test('fails when the executable cannot start', () => {
  const result = spawnSync(process.execPath, [checker, path.join(__dirname, 'missing-godot-executable')], { encoding: 'utf8' });
  assert.equal(result.status, 1);
});

test('real Godot fails validation when a loaded script has a parse error', { skip: !process.env.GODOT_BIN }, () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'warlords-godot-gate-'));
  try {
    fs.writeFileSync(path.join(dir, 'project.godot'), 'config_version=5\n');
    fs.writeFileSync(path.join(dir, 'bad.gd'), 'extends Node\nfunc broken(:\n');
    fs.writeFileSync(path.join(dir, 'driver.gd'), 'extends SceneTree\nfunc _initialize() -> void:\n    load("res://bad.gd")\n    quit(0)\n');
    const result = spawnSync(process.execPath, [checker, process.env.GODOT_BIN, '--headless', '--path', dir, '--script', 'res://driver.gd'], { encoding: 'utf8' });
    assert.equal(result.status, 1);
    assert.match(result.stderr + result.stdout, /SCRIPT ERROR: Parse Error/);
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
});
