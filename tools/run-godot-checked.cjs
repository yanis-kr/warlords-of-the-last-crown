// Preserve Godot's output while treating engine/script diagnostics as failures,
// including errors printed by a script that nevertheless exits successfully.
const { spawn } = require('node:child_process');
const { StringDecoder } = require('node:string_decoder');

const [executable, ...args] = process.argv.slice(2);
if (!executable) {
  console.error('Usage: node tools/run-godot-checked.cjs <godot> [arguments...]');
  process.exit(2);
}

let diagnostic = false;
let spawnFailed = false;
function inspect(stream, destination) {
  const decoder = new StringDecoder('utf8');
  let pending = '';
  function scan(text, final = false) {
    pending += text;
    const lines = pending.split(/[\r\n]/);
    pending = final ? '' : lines.pop();
    for (const line of lines) {
      const plain = line.replace(/\x1b\[[0-9;]*m/g, '');
      if (/^\s*(?:SCRIPT ERROR|ERROR):/.test(plain)) diagnostic = true;
    }
  }
  stream.on('data', chunk => {
    destination.write(chunk);
    scan(decoder.write(chunk));
  });
  stream.on('end', () => scan(decoder.end(), true));
}

const child = spawn(executable, args, { stdio: ['inherit', 'pipe', 'pipe'] });
inspect(child.stdout, process.stdout);
inspect(child.stderr, process.stderr);
child.on('error', error => {
  console.error(`Could not start Godot: ${error.message}`);
  spawnFailed = true;
  process.exitCode = 1;
});
child.on('close', (code, signal) => {
  if (diagnostic) console.error('Godot emitted an error diagnostic; validation failed.');
  process.exitCode = diagnostic || signal || spawnFailed ? 1 : (code ?? 1);
});
