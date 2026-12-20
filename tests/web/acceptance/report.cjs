// Appends one result row per acceptance step; tools/acceptance-report.cjs merges these with the screenshots.
const fs = require('node:fs');
const path = require('node:path');
const { OUT } = require('./helpers.cjs');

function record(session, step, status, detail = '') {
  const dir = path.join(OUT, `${session.size.width}x${session.size.height}`);
  fs.mkdirSync(dir, { recursive: true });
  fs.appendFileSync(path.join(dir, 'steps.jsonl'), JSON.stringify({ test: session.testInfo.title, step, status, detail, at: new Date().toISOString() }) + '\n');
}
module.exports = { record };
