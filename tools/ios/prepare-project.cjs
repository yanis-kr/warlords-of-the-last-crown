// Writes a copy of the project with the iOS settings applied, so that project.godot, export_presets.cfg and the web
// export stay as they are. See docs/ios/architecture.md.
// Run: node tools/ios/prepare-project.cjs <output folder>
// Settings (environment): IOS_BUNDLE_ID, IOS_TEAM_ID, IOS_APP_NAME, IOS_BUILD_NUMBER, IOS_COMMIT
const fs = require('node:fs');
const path = require('node:path');
const { execFileSync } = require('node:child_process');

// Example values. They let an unsigned build work without an Apple account and cannot be used to sign.
const DEFAULTS = { bundleId: 'com.example.wotlc', teamId: '0000000000', appName: 'Last Crown', buildNumber: '1' };

// Not part of the game.
const LEFT_OUT = /^(?:\.claude|\.github|\.vscode|docs|platform|tests|tools|web)\//;

const PROJECT_SETTINGS = appName => ({
  application: {
    'config/name': JSON.stringify(appName),
    'boot_splash/image': '"res://ios_app/launch.png"',
    'boot_splash/bg_color': 'Color(0.047, 0.086, 0.188, 1)',
  },
  // 6 = follow the sensor. finish-xcode-project.cjs then limits the iPhone to portrait; the iPad turns freely.
  display: { 'window/handheld/orientation': '6' },
  // Godot refuses to export for iOS without it. It changes no picture: none is VRAM-compressed.
  rendering: { 'textures/vram_compression/import_etc2_astc': 'true' },
});

function options(env) {
  const result = {
    bundleId: env.IOS_BUNDLE_ID || DEFAULTS.bundleId,
    teamId: env.IOS_TEAM_ID || DEFAULTS.teamId,
    appName: env.IOS_APP_NAME || DEFAULTS.appName,
    buildNumber: env.IOS_BUILD_NUMBER || DEFAULTS.buildNumber,
  };
  if (!/^[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+$/.test(result.bundleId)) throw new Error('IOS_BUNDLE_ID must look like com.example.game.');
  if (!/^[A-Z0-9]{10}$/.test(result.teamId)) throw new Error('IOS_TEAM_ID must be 10 capital letters or digits.');
  if (!/^[\p{L}\p{N} '’-]{1,30}$/u.test(result.appName)) throw new Error('IOS_APP_NAME may contain letters, digits, spaces, apostrophes and hyphens (at most 30).');
  if (!/^\d+(?:\.\d+){0,2}$/.test(result.buildNumber)) throw new Error('IOS_BUILD_NUMBER must be one to three numbers separated by points.');
  return result;
}

function applySettings(text, settings) {
  const lines = text.split(/\r?\n/);
  for (const [section, values] of Object.entries(settings)) {
    let start = lines.indexOf(`[${section}]`);
    if (start < 0) {
      lines.push('', `[${section}]`);
      start = lines.length - 1;
    }
    for (const [key, value] of Object.entries(values)) {
      let end = lines.findIndex((line, index) => index > start && /^\[[^\]]+\]$/.test(line));
      if (end < 0) end = lines.length;
      const at = lines.findIndex((line, index) => index > start && index < end && line.startsWith(`${key}=`));
      if (at < 0) lines.splice(start + 1, 0, `${key}=${value}`);
      else lines[at] = `${key}=${value}`;
    }
  }
  return lines.join('\n');
}

function shortVersion(project) {
  const version = /^config\/version="(\d+\.\d+(?:\.\d+)?)"$/m.exec(project.replace(/\r/g, ''));
  if (!version) throw new Error('project.godot has no config/version of the form 1.2 or 1.2.3.');
  return version[1];
}

function fillPreset(template, values) {
  return template.replace(/^;.*\r?\n/gm, '').replace(/\{\{(\w+)\}\}/g, (_, name) => {
    if (!(name in values)) throw new Error(`Unknown preset value ${name}.`);
    return JSON.stringify(values[name]);
  });
}

function prepare(root, out, env) {
  const chosen = options(env);
  const target = path.resolve(out);
  if (fs.existsSync(target) && fs.readdirSync(target).length) throw new Error(`${target} is not empty.`);
  const files = execFileSync('git', ['ls-files', '-z'], { cwd: root, encoding: 'utf8', maxBuffer: 1 << 26 }).split('\0')
    .filter(file => file && !LEFT_OUT.test(file));
  for (const file of files) {
    const to = path.join(target, file);
    fs.mkdirSync(path.dirname(to), { recursive: true });
    fs.copyFileSync(path.join(root, file), to);
  }
  // platform/ios has a .gdignore for the web export; the app's pictures go to a folder Godot reads.
  fs.mkdirSync(path.join(target, 'ios_app'));
  for (const picture of ['app-icon.png', 'launch.png']) {
    fs.copyFileSync(path.join(root, 'platform/ios', picture), path.join(target, 'ios_app', picture));
  }
  const project = fs.readFileSync(path.join(root, 'project.godot'), 'utf8');
  const version = shortVersion(project);
  fs.writeFileSync(path.join(target, 'project.godot'), applySettings(project, PROJECT_SETTINGS(chosen.appName)));
  const template = fs.readFileSync(path.join(root, 'platform/ios/export_presets.cfg'), 'utf8');
  fs.writeFileSync(path.join(target, 'export_presets.cfg'), fillPreset(template, {
    TEAM_ID: chosen.teamId, BUNDLE_ID: chosen.bundleId, SHORT_VERSION: version, BUILD_NUMBER: chosen.buildNumber,
  }));
  const commit = env.IOS_COMMIT || execFileSync('git', ['rev-parse', 'HEAD'], { cwd: root, encoding: 'utf8' }).trim();
  fs.writeFileSync(path.join(target, 'build_commit.txt'), `${commit}\n`);
  return { ...chosen, version, commit, files: files.length };
}

if (require.main === module) {
  const [out] = process.argv.slice(2);
  if (!out) {
    console.error('Usage: node tools/ios/prepare-project.cjs <output folder>');
    process.exit(2);
  }
  const result = prepare(path.resolve(__dirname, '../..'), out, process.env);
  console.log(`Staged ${result.files} files: ${result.appName} ${result.version} (${result.buildNumber}), commit ${result.commit}`);
}

module.exports = { applySettings, fillPreset, options, shortVersion };
