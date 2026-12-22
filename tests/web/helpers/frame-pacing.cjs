// Frame pacing of the page over `ms` milliseconds, from requestAnimationFrame. In emulated WebKit the renderer runs in
// software, so these numbers catch a stalled renderer or a relative change; they say nothing about a physical phone.
async function framePacing(page, ms = 3000) {
  const frames = await page.evaluate(ms => new Promise(resolve => {
    const deltas = [];
    let last = performance.now();
    const end = last + ms;
    const tick = now => {
      deltas.push(now - last); last = now;
      if (now < end) requestAnimationFrame(tick); else resolve(deltas);
    };
    requestAnimationFrame(tick);
  }), ms);
  const sorted = [...frames].sort((a, b) => a - b);
  return { frames: frames.length, medianMs: +sorted[Math.floor(sorted.length / 2)].toFixed(1),
    p95Ms: +sorted[Math.floor(sorted.length * 0.95)].toFixed(1), emulation: true };
}
module.exports = { framePacing };
