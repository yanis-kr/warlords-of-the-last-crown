const fs = require('node:fs');

const documentationFiles = new Set([
  'README.md',
  'CHANGELOG.md',
  'CONTRIBUTING.md',
  'CODE_OF_CONDUCT.md',
  'SECURITY.md',
]);

const featureFiles = [
  [/^scripts\/ui\/(?:settlement_(?:management|summary)|recruit(?:_all_preview|ment_panel)|construction_panel|tavern_panel)\./, 'settlement'],
  [/^scripts\/ui\/(?:battle_report|attack_confirmation)\./, 'combat'],
  [/^scripts\/ui\/(?:new_day_report|artifact_panel)\./, 'reports'],
  [/^scripts\/ui\/movement_ring(?:_overlay)?\./, 'movement'],
];

function classify(paths) {
  if (!Array.isArray(paths) || paths.length === 0) return { tier: 'full', groups: ['all'] };
  if (paths.every(file => typeof file === 'string'
    && (file.startsWith('docs/') || documentationFiles.has(file)))) {
    return { tier: 'docs', groups: [] };
  }

  const groups = new Set();
  for (const file of paths) {
    if (typeof file !== 'string' || file.startsWith('tests/') || file.startsWith('.github/')
      || file.startsWith('scripts/core/') || file.startsWith('assets/') || file.startsWith('scenes/')) {
      return { tier: 'full', groups: ['all'] };
    }
    if (file === 'scripts/ui/main.gd' || file === 'scripts/ui/responsive_shell.gd'
      || file === 'scripts/ui/settlement_troop_slots.gd') return { tier: 'full', groups: ['all'] };
    const match = featureFiles.find(([pattern]) => pattern.test(file));
    if (match) groups.add(match[1]);
    else return { tier: 'full', groups: ['all'] };
  }
  if (groups.size > 1) return { tier: 'full', groups: ['all'] };
  return groups.size ? { tier: 'extended', groups: [...groups] } : { tier: 'full', groups: ['all'] };
}

// Shared UI, layout, touch handling and navigation (scripts/ui, scenes, assets, the web page, browser tests and their configuration) can break
// screens far from the edited file, and the fast suite cannot see that. Pull requests touching them run the
// matching Extended browser groups before merge; docs and engine-only changes stay on the fast suite.
const sharedUiPrefixes = ['scripts/ui/', 'scenes/', 'assets/', 'tests/web/', 'web/', 'playwright.', 'project.godot', 'package'];
function shouldRunExtendedBeforeMerge(paths) {
  return Array.isArray(paths) && paths.some(file => typeof file === 'string'
    && sharedUiPrefixes.some(prefix => file.startsWith(prefix)));
}

function shouldRunResponsiveMaps(tier, groups) {
  return tier === 'extended' && groups.some(group => group === 'settlement' || group === 'movement');
}

if (require.main === module) {
  const input = fs.readFileSync(0, 'utf8');
  const paths = input.split(/\r?\n/).filter(Boolean);
  const result = classify(paths);
  const runExtended = result.tier !== 'docs' && shouldRunExtendedBeforeMerge(paths);
  if (process.env.GITHUB_OUTPUT) {
    fs.appendFileSync(process.env.GITHUB_OUTPUT,
      `tier=${result.tier}\ngroups=${result.groups.join(',')}\nresponsive_maps=${shouldRunResponsiveMaps(result.tier, result.groups)}
run_extended=${runExtended}\n`);
  }
  process.stdout.write(`${result.tier}: ${result.groups.join(',') || 'no game changes'}\n`);
}

module.exports = { classify, shouldRunResponsiveMaps, shouldRunExtendedBeforeMerge };
