const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('path');
const { brokenLinks } = require('../tools/check-doc-links.cjs');

test('every relative link in the documentation leads to a file and heading that exist', () => {
  assert.deepEqual(brokenLinks(path.resolve(__dirname, '..')), []);
});
