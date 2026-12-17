const fs = require('node:fs');

const documentationFiles = new Set([
  'README.md',
  'CHANGELOG.md',
  'CONTRIBUTING.md',
  'CODE_OF_CONDUCT.md',
  'SECURITY.md',
]);

function requiresFullValidation(paths) {
  if (!Array.isArray(paths) || paths.length === 0) return true;
  return paths.some(file => typeof file !== 'string'
    || !(file.startsWith('docs/') || documentationFiles.has(file)));
}

if (require.main === module) {
  const input = fs.readFileSync(0, 'utf8');
  const paths = input.split(/\r?\n/).filter(Boolean);
  const fullValidation = requiresFullValidation(paths);
  if (process.env.GITHUB_OUTPUT) {
    fs.appendFileSync(process.env.GITHUB_OUTPUT, `full_validation=${fullValidation}\n`);
  }
  process.stdout.write(`${fullValidation ? 'Full validation required' : 'Documentation-only change'}\n`);
}

module.exports = { requiresFullValidation };
