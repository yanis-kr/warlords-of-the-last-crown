// Consolidated product acceptance report: merges Playwright results, per-step records, screenshot manifests, the
// independent visual review and curated findings into test-results/acceptance/report.md and report.html.
// Usage: node tools/acceptance-report.cjs
const fs = require('node:fs');
const path = require('node:path');

const root = path.resolve(__dirname, '..');
const out = path.join(root, 'test-results/acceptance');
const readJsonl = file => (fs.existsSync(file) ? fs.readFileSync(file, 'utf8').split('\n').filter(Boolean).map(l => JSON.parse(l)) : []);
const readJson = (file, fallback) => (fs.existsSync(file) ? JSON.parse(fs.readFileSync(file, 'utf8')) : fallback);
const slash = p => p.replace(/\\/g, '/');
const esc = t => String(t).replace(/&/g, '&amp;').replace(/</g, '&lt;');

const results = readJson(path.join(out, 'results.json'), { suites: [] });
const tests = [];
(function walk(suites) {
  for (const suite of suites || []) {
    for (const spec of suite.specs || []) {
      for (const t of spec.tests || []) {
        const last = (t.results || []).slice(-1)[0] || {};
        tests.push({ title: spec.title, project: t.projectName, status: last.status || t.status || 'unknown', ms: last.duration || 0, error: ((last.error || {}).message || '').split('\n')[0] });
      }
    }
    walk(suite.suites);
  }
})(results.suites);

const sizes = ['375x667', '430x932'].filter(s => fs.existsSync(path.join(out, s)));
const unique = rows => [...new Map(rows.map(r => [`${r.test}|${r.step}`, r])).values()];
const steps = Object.fromEntries(sizes.map(s => [s, unique(readJsonl(path.join(out, s, 'steps.jsonl')))]));
const shots = Object.fromEntries(sizes.map(s => [s, unique(readJsonl(path.join(out, s, 'manifest.jsonl')).map(x => ({ test: x.test, step: x.name, file: slash(x.file) })))]));
const findings = readJson(path.join(root, 'tests/web/acceptance/findings.json'), { defects: [], uncertainties: [] });
const reviewFile = path.join(root, 'docs/evidence/v011-acceptance/visual-review.md');
const review = fs.existsSync(reviewFile) ? fs.readFileSync(reviewFile, 'utf8') : '_Independent visual review not recorded in this run._';
let sha = process.env.WARLORDS_EXPECTED_SHA || 'unknown';
if (sha === 'unknown') {
  try { sha = require('node:child_process').execSync('git rev-parse HEAD', { cwd: root }).toString().trim(); } catch { /* keep unknown */ }
}

const ran = tests.filter(t => t.status !== 'skipped');
const passed = ran.filter(t => ['passed', 'expected'].includes(t.status)).length;
const failed = ran.length - passed;
const skipped = tests.length - ran.length;
const openDefects = findings.defects.filter(d => !['fixed', 'not a defect', 'info', 'documented behaviour'].some(k => String(d.status).startsWith(k)));
const ok = failed === 0 && ran.length > 0 && openDefects.length === 0;
const physicalOnly = findings.physical_device_only || [];

let md = `# WotLC v0.11 product acceptance report\n\nBuild: \`${sha}\` · emulated iPhone WebKit only · generated ${new Date().toISOString()}\n\n`;
md += `**Result: ${ok ? 'PASS' : 'FAIL'}** — ${passed} passed, ${failed} failed, ${skipped} skipped, ${openDefects.length} open defects, ${physicalOnly.length} physical-device-only requirements. A green workflow alone is not acceptance: open defects fail this report. Physical-device acceptance (#463) is NOT claimed.\n\n## Test results\n\n| Test | Project | Status | Seconds |\n| --- | --- | --- | --- |\n`;
for (const t of tests) md += `| ${t.title} | ${t.project} | ${t.status}${t.error ? ' — ' + t.error : ''} | ${(t.ms / 1000).toFixed(0)} |\n`;
md += `
## Requirement status

- **Passed:** ${passed} automated tests
- **Failed:** ${failed}${failed ? ': ' + tests.filter(t => !['passed', 'expected', 'skipped'].includes(t.status)).map(t => t.title).join('; ') : ''}
- **Skipped:** ${skipped}${skipped ? ': ' + tests.filter(t => t.status === 'skipped').map(t => t.title + ' [' + t.project + ']').join('; ') : ' (none; the former per-size skips were removed by generating one test per project)'}
- **Open defects:** ${openDefects.length ? openDefects.map(d => d.id).join(', ') : 'none'}
- **Physical-device only (not automatable; owner acceptance #463):**
${physicalOnly.map(r => '  - ' + r).join('\n')}
`;
for (const size of sizes) {
  md += `\n## Steps at ${size}\n\n| Test | Step | Status | Detail |\n| --- | --- | --- | --- |\n`;
  for (const r of steps[size]) md += `| ${r.test.replace(/^@acceptance /, '')} | ${r.step} | ${r.status} | ${r.detail || ''} |\n`;
  md += `\n### Screenshots at ${size}\n\n`;
  for (const m of shots[size]) md += `- [${m.step}](${m.file})\n`;
}
md += '\n## Defects and findings\n\n| ID | Severity | Finding | Status | Evidence |\n| --- | --- | --- | --- | --- |\n';
for (const d of findings.defects) md += `| ${d.id} | ${d.severity} | ${d.title} | ${d.status} | ${d.evidence} |\n`;
md += `\n## Independent visual review\n\n${review}\n\n## Accepted deferrals (#235)\n\n${(findings.accepted_deferrals || []).map(u => `- ${u}`).join('\n')}\n\n## Remaining uncertainties\n\n${findings.uncertainties.map(u => `- ${u}`).join('\n')}\n`;
fs.mkdirSync(out, { recursive: true });
fs.writeFileSync(path.join(out, 'report.md'), md);

let html = '<!doctype html><meta charset="utf-8"><title>WotLC v0.11 acceptance</title><style>body{font:14px system-ui;max-width:1100px;margin:2em auto;padding:0 1em}table{border-collapse:collapse}td,th{border:1px solid #ccc;padding:4px 8px}.pass{color:#0a7}.fail{color:#c22}img{width:180px;margin:4px;border:1px solid #888}</style>';
html += `<h1>WotLC v0.11 product acceptance</h1><p>Build <code>${esc(sha)}</code> — <b class="${ok ? 'pass' : 'fail'}">${ok ? 'PASS' : 'FAIL'}</b>: ${passed} passed, ${failed} failed. Emulated WebKit only; #463 remains open.</p>`;
for (const size of sizes) {
  html += `<h2>${size}</h2><table><tr><th>Test</th><th>Step</th><th>Status</th><th>Detail</th></tr>`;
  for (const r of steps[size]) html += `<tr><td>${esc(r.test.replace(/^@acceptance /, ''))}</td><td>${esc(r.step)}</td><td class="${r.status === 'fail' ? 'fail' : 'pass'}">${r.status}</td><td>${esc(r.detail || '')}</td></tr>`;
  html += '</table><p>' + shots[size].map(m => `<a href="${m.file}"><img loading="lazy" src="${m.file}" alt="${esc(m.step)}" title="${esc(m.step)}"></a>`).join('') + '</p>';
}
html += `<h2>Defects and findings</h2><ul>${findings.defects.map(d => `<li><b>${d.id}</b> [${d.severity}] ${esc(d.title)} — ${esc(d.status)} (${esc(d.evidence)})</li>`).join('')}</ul>`;
html += `<h2>Remaining uncertainties</h2><ul>${findings.uncertainties.map(u => `<li>${esc(u)}</li>`).join('')}</ul>`;
fs.writeFileSync(path.join(out, 'report.html'), html);
console.log(`Acceptance report: ${path.join(out, 'report.md')} (${passed} passed, ${failed} failed)`);
process.exit(ok ? 0 : 1);
