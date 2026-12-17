const groups = {
  combat: '@combat',
  mobile: '@mobile',
  movement: '@movement',
  reports: '@reports',
  settlement: '@settlement',
};

const selected = (process.argv[2] || '').split(',').filter(Boolean);
if (selected.includes('all')) {
  process.stdout.write('@extended');
} else {
  const tags = selected.map(group => groups[group]);
  if (tags.some(tag => !tag)) throw new Error(`Unknown CI regression group: ${selected.find(group => !groups[group])}`);
  process.stdout.write(`(?=.*@extended)(?=.*(?:${tags.join('|')}))`);
}
