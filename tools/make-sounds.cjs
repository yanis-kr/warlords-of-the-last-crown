// Writes the game's sound effects (#655) from formulas, so every sample is original and can be made again:
//   node tools/make-sounds.cjs
// 22050 Hz, 16-bit mono WAV in assets/sounds. The noise comes from a fixed seed, so repeated runs give the same files.
const fs = require('fs');
const path = require('path');

const RATE = 22050;
const TAU = Math.PI * 2;
let seed = 1;
const noise = () => { seed = (seed * 16807) % 2147483647; return seed / 1073741823.5 - 1; };
const note = n => 440 * 2 ** ((n - 69) / 12); // MIDI number to Hz

// Adds a voice: start and length in seconds, sample(t) in -1..1; a 4 ms fade at both ends avoids clicks.
function add(out, start, length, sample) {
  const first = Math.round(start * RATE), count = Math.round(length * RATE);
  for (let i = 0; i < count && first + i < out.length; i++) {
    const t = i / RATE;
    out[first + i] += sample(t) * Math.min(1, t / 0.004, (length - t) / 0.004);
  }
}
const horn = (hz, length) => t => {
  let sum = 0;
  for (let k = 1; k <= 5; k++) sum += Math.sin(TAU * hz * k * t) / k ** 1.4;
  return 0.3 * sum * Math.min(1, t / 0.03) * Math.min(1, (length - t) / 0.12);
};
const bell = (hz, decay, level) => t =>
  level * Math.exp(-t / decay) * (Math.sin(TAU * hz * t) + 0.4 * Math.sin(TAU * hz * 2.76 * t) * Math.exp(-t / (decay / 2)));
// Noise through a one-pole low-pass, for wood and hooves.
const thud = (hz, decay, soft) => { let last = 0; return t => {
  last += (noise() - last) * soft;
  return Math.exp(-t / decay) * (0.6 * Math.sin(TAU * hz * t) + 0.7 * last);
}; };

const SOUNDS = {
  tap: [0.06, 0.16, out => add(out, 0, 0.06, thud(520, 0.012, 0.5))],
  step: [0.3, 0.22, out => { add(out, 0, 0.12, thud(105, 0.03, 0.2)); add(out, 0.13, 0.12, thud(90, 0.03, 0.2)); }],
  hit: [0.4, 0.3, out => {
    add(out, 0, 0.06, thud(180, 0.02, 0.6));
    for (const [hz, level] of [[1730, 0.4], [2590, 0.3], [3870, 0.2], [5210, 0.1]]) add(out, 0.005, 0.39, bell(hz, 0.08, level));
  }],
  reward: [0.6, 0.26, out => { add(out, 0, 0.3, bell(note(88), 0.09, 0.6)); add(out, 0.09, 0.5, bell(note(95), 0.14, 0.7)); }],
  day: [0.9, 0.24, out => { add(out, 0, 0.35, horn(note(60), 0.35)); add(out, 0.3, 0.6, horn(note(67), 0.6)); }],
  victory: [1.3, 0.32, out => {
    [[67, 0, 0.2], [72, 0.17, 0.2], [76, 0.34, 0.2]].forEach(([n, start, length]) => add(out, start, length, horn(note(n), length)));
    for (const n of [67, 72, 79]) add(out, 0.51, 0.79, horn(note(n), 0.79));
  }],
  defeat: [1.3, 0.28, out => {
    [[57, 0, 0.4], [53, 0.36, 0.4]].forEach(([n, start, length]) => add(out, start, length, horn(note(n), length)));
    for (const n of [50, 38]) add(out, 0.72, 0.58, horn(note(n), 0.58));
  }],
};

const folder = path.join(__dirname, '..', 'assets', 'sounds');
fs.mkdirSync(folder, { recursive: true });
for (const [name, [length, peak, compose]] of Object.entries(SOUNDS)) {
  seed = 1;
  const out = new Float64Array(Math.round(length * RATE));
  compose(out);
  const loudest = out.reduce((most, value) => Math.max(most, Math.abs(value)), 1e-9);
  const file = Buffer.alloc(44 + out.length * 2);
  file.write('RIFF', 0); file.writeUInt32LE(36 + out.length * 2, 4); file.write('WAVEfmt ', 8);
  file.writeUInt32LE(16, 16); file.writeUInt16LE(1, 20); file.writeUInt16LE(1, 22);
  file.writeUInt32LE(RATE, 24); file.writeUInt32LE(RATE * 2, 28); file.writeUInt16LE(2, 32); file.writeUInt16LE(16, 34);
  file.write('data', 36); file.writeUInt32LE(out.length * 2, 40);
  out.forEach((value, i) => file.writeInt16LE(Math.round(value / loudest * peak * 32767), 44 + i * 2));
  fs.writeFileSync(path.join(folder, `${name}.wav`), file);
  console.log(`${name}.wav ${file.length} bytes`);
}
