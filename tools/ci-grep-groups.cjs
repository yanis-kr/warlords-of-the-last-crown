const groupTags = {
  combat: '@combat',
  mobile: '@mobile',
  movement: '@movement',
  reports: '@reports',
  settlement: '@settlement',
};

const selected = (process.argv[2] || '').split(',').filter(Boolean);
function buildGrep(selectedGroups) {
  if (!Array.isArray(selectedGroups) || selectedGroups.length === 0) throw new Error('At least one Extended group is required');
  if (selectedGroups.includes('all')) return '@extended';
  const tags = selectedGroups.map(group => groupTags[group]);
  if (tags.some(tag => !tag)) throw new Error(`Unknown CI regression group: ${selectedGroups.find(group => !groupTags[group])}`);
  return `(?=.*@extended)(?=.*(?:${tags.join('|')}))`;
}

if (require.main === module) process.stdout.write(buildGrep(selected));
module.exports = { buildGrep, groups: groupTags };
