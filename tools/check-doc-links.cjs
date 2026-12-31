// Every relative link in the Markdown files must lead to a file, and to a heading if it names one (#934).
const fs = require('fs');
const path = require('path');
const { execFileSync } = require('child_process');

// The way GitHub names headings: lower case, punctuation removed, spaces to hyphens, repeats numbered.
function anchors(text) {
  const seen = {};
  const names = new Set();
  let fenced = false;
  for (const line of text.split(/\r?\n/)) {
    if (/^\s*(```|~~~)/.test(line)) fenced = !fenced;
    const heading = !fenced && line.match(/^#{1,6}\s+(.*?)\s*#*$/);
    if (heading) {
      const name = heading[1].replace(/\[([^\]]*)\]\([^)]*\)/g, '$1').toLowerCase()
        .replace(/[^\p{L}\p{N}\p{M}\s_-]/gu, '').replace(/\s/g, '-');
      names.add(seen[name] === undefined ? name : `${name}-${seen[name]}`);
      seen[name] = (seen[name] ?? 0) + 1;
    }
    for (const id of line.matchAll(/<a (?:id|name)="([^"]+)"/g)) names.add(id[1]);
  }
  return names;
}

function brokenLinks(root) {
  const files = execFileSync('git', ['ls-files', '--cached', '--others', '--exclude-standard', '*.md'], { cwd: root, encoding: 'utf8' })
    .split('\n').filter((file) => file && fs.existsSync(path.join(root, file)));
  const broken = [];
  for (const file of new Set(files)) {
    const text = fs.readFileSync(path.join(root, file), 'utf8').replace(/^\s*(```|~~~)[\s\S]*?^\s*\1/gm, '');
    for (const [, target] of text.matchAll(/\]\(<?([^)\s>]+)>?(?:\s+"[^"]*")?\)/g)) {
      if (/^[a-z][a-z+.-]*:/i.test(target)) continue;
      const [name, anchor] = decodeURI(target).split('#');
      const to = name ? path.join(root, path.dirname(file), name) : path.join(root, file);
      if (!fs.existsSync(to)) broken.push(`${file}: ${target}`);
      else if (anchor && to.endsWith('.md') && !anchors(fs.readFileSync(to, 'utf8')).has(anchor)) broken.push(`${file}: ${target} (no such heading)`);
    }
  }
  return broken;
}

module.exports = { brokenLinks };

if (require.main === module) {
  const broken = brokenLinks(path.resolve(__dirname, '..'));
  if (broken.length) console.error(broken.join('\n'));
  console.log(broken.length ? `${broken.length} broken links` : 'No broken links');
  process.exitCode = broken.length ? 1 : 0;
}
