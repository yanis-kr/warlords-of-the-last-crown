// Minimal decoder for Godot 4 var_to_bytes() payloads, enough to read the authoritative
// campaign snapshot out of a confirmed save (header: magic u32, version u32, 32-byte hash).
const HEADER_BYTES = 8 + 32;

function decodeVariant(buffer, offset = 0) {
  const view = new DataView(buffer.buffer, buffer.byteOffset, buffer.byteLength);
  let pos = offset;
  const u32 = () => { const v = view.getUint32(pos, true); pos += 4; return v; };
  const readString = () => {
    const length = u32();
    const text = Buffer.from(buffer.subarray(pos, pos + length)).toString('utf8');
    pos += length + ((4 - (length % 4)) % 4);
    return text;
  };
  // Typed containers (Godot 4.4+) carry a builtin type id or a class/script name before the payload.
  const skipTypeInfo = kind => { if (kind === 1) u32(); else if (kind >= 2) readString(); };
  const read = () => {
    const header = u32();
    const type = header & 0xffff;
    const wide = (header & 0x10000) !== 0;
    switch (type) {
      case 0: return null;
      case 1: return u32() !== 0;
      case 2: {
        if (wide) { const v = view.getBigInt64(pos, true); pos += 8; if (v > 9007199254740991n || v < -9007199254740991n) throw new Error('Int exceeds safe range'); return Number(v); }
        const v = view.getInt32(pos, true); pos += 4; return v;
      }
      case 3: {
        if (wide) { const v = view.getFloat64(pos, true); pos += 8; return v; }
        const v = view.getFloat32(pos, true); pos += 4; return v;
      }
      case 4: case 21: return readString();
      case 5: { const v = [view.getFloat32(pos, true), view.getFloat32(pos + 4, true)]; pos += 8; return { x: v[0], y: v[1] }; }
      case 8: { const v = [0, 1, 2, 3].map(i => view.getInt32(pos + 4 * i, true)); pos += 16; return v; }
      case 6: { const v = { x: view.getInt32(pos, true), y: view.getInt32(pos + 4, true) }; pos += 8; return v; }
      case 27: {
        skipTypeInfo((header >> 16) & 3); skipTypeInfo((header >> 18) & 3);
        const count = u32() & 0x7fffffff;
        const out = {};
        for (let i = 0; i < count; i++) { const key = read(); const name = typeof key === 'object' ? JSON.stringify(key) : key; if (name in out) throw new Error(`Duplicate dictionary key ${name}`); out[name] = read(); }
        return out;
      }
      case 28: {
        skipTypeInfo((header >> 16) & 3);
        const count = u32() & 0x7fffffff;
        const out = [];
        for (let i = 0; i < count; i++) out.push(read());
        return out;
      }
      case 29: {
        const length = u32();
        const bytes = Array.from(buffer.subarray(pos, pos + length));
        pos += length + ((4 - (length % 4)) % 4);
        return bytes;
      }
      case 30: { const n = u32(); const out = []; for (let i = 0; i < n; i++) { out.push(view.getInt32(pos, true)); pos += 4; } return out; }
      case 31: { const n = u32(); const out = []; for (let i = 0; i < n; i++) { out.push(Number(view.getBigInt64(pos, true))); pos += 8; } return out; }
      case 34: { const n = u32(); const out = []; for (let i = 0; i < n; i++) out.push(readString()); return out; }
      default: throw new Error(`Unsupported Godot variant type ${type} at byte ${pos - 4}`);
    }
  };
  const value = read();
  if (pos !== buffer.length) throw new Error(`Decoded ${pos} of ${buffer.length} bytes`);
  return value;
}

function decodeCampaignSave(bytes) {
  const buffer = Buffer.from(bytes);
  if (buffer.readUInt32LE(0) !== 0x574c5443) throw new Error('Not a campaign save');
  if (buffer.readUInt32LE(4) < 1) throw new Error('Bad save version');
  const digest = require('node:crypto').createHash('sha256').update(buffer.subarray(HEADER_BYTES)).digest();
  if (!digest.equals(buffer.subarray(8, HEADER_BYTES))) throw new Error('Save digest mismatch');
  return decodeVariant(buffer, HEADER_BYTES);
}

module.exports = { decodeVariant, decodeCampaignSave };
