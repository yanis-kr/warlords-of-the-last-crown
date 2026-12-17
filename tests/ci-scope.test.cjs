const { test } = require('node:test');
const assert = require('node:assert/strict');
const { requiresFullValidation } = require('../tools/classify-ci-scope.cjs');

test('fails closed when the change list is missing or empty', () => {
  assert.equal(requiresFullValidation([]), true);
  assert.equal(requiresFullValidation(null), true);
});

test('allows only documentation paths to skip game validation', () => {
  assert.equal(requiresFullValidation(['docs/TAD.md', 'README.md']), false);
  assert.equal(requiresFullValidation(['CONTRIBUTING.md']), false);
});

test('runtime, workflow and unknown paths require full validation', () => {
  for (const file of ['scripts/core/game_state.gd', '.github/workflows/ci.yml', 'docs-helper.js']) {
    assert.equal(requiresFullValidation([file]), true, file);
  }
});

test('mixed documentation and runtime changes require full validation', () => {
  assert.equal(requiresFullValidation(['docs/TAD.md', 'tests/test_runner.gd']), true);
});
