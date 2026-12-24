// Package one Godot export as an atomic, commit-addressed Pages artifact.
const fs = require('node:fs');
const path = require('node:path');
const [output, commit] = process.argv.slice(2);
if (!output || !/^[a-f0-9]{40}$/.test(commit || '')) throw Error('Usage: node tools/package-web.cjs <export-dir> <full-git-sha>');
const root = path.resolve(output);
for (const file of ['index.html', 'index.js', 'index.wasm', 'index.pck']) {
  if (!fs.statSync(path.join(root, file)).size) throw Error(`Missing or empty ${file}`);
}
const files = fs.readdirSync(root);
const build = path.join(root, 'builds', commit);
fs.mkdirSync(build, {recursive: true});
for (const file of files) fs.renameSync(path.join(root, file), path.join(build, file));
const html = path.join(build, 'index.html');
let contents = fs.readFileSync(html, 'utf8');
if (!contents.includes('</head>') || !contents.includes('</body>')) throw Error('Unexpected Godot HTML');
contents = contents.replace('</head>', `<meta name="game-build" content="${commit}">\n</head>`)
  .replace('</body>', '<script src="music.js"></script>\n<script src="save-status.js"></script>\n<script src="update.js"></script>\n</body>');
fs.writeFileSync(html, contents);
fs.copyFileSync('web/update.js', path.join(build, 'update.js'));
fs.copyFileSync('web/music.js', path.join(build, 'music.js'));
fs.copyFileSync('web/save-status.js', path.join(build, 'save-status.js'));
for (const file of ['index.html', 'bootstrap.js', 'index.service.worker.js']) fs.copyFileSync(path.join('web', file), path.join(root, file));
fs.writeFileSync(path.join(root, 'version.json'), JSON.stringify({commit}) + '\n');
