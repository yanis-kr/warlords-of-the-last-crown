// Plays the background music (#731) for scripts/ui/music.gd. The browser decodes the files outside the game's thread
// and repeats them by itself, so a slow frame of the game cannot be heard.
window.wotlcMusic = (() => {
  const RATE = 22050; // the files' own rate; decoding at the device's rate would double the memory
  const FADE = 0.4;   // time constant in seconds: most of a change is over in about one second
  const tracks = {};
  let context = null, output = null, wanted = '';

  function begin(track) {
    const source = context.createBufferSource(), gain = context.createGain();
    source.buffer = track.buffer;
    source.loop = true;
    if (track.to > 0) { source.loopStart = track.from; source.loopEnd = track.to; }
    gain.gain.value = 0;
    source.connect(gain).connect(output);
    source.start();
    track.voice = {source, gain};
  }
  function fade(track, level) {
    const now = context.currentTime, volume = track.voice.gain.gain;
    volume.cancelScheduledValues(now);
    volume.setTargetAtTime(level, now, FADE);
  }
  function update() {
    if (!context) return;
    for (const [name, track] of Object.entries(tracks)) {
      if (name === wanted) {
        if (!track.buffer) continue;
        if (!track.voice) begin(track);
        fade(track, track.level);
      } else if (track.voice) {
        fade(track, 0);
        // The map piece goes on unheard during a battle and returns where it is; everything else ends.
        if (name !== 'map' || !wanted) {
          track.voice.source.stop(context.currentTime + FADE * 6);
          track.voice = null;
        }
      }
    }
  }
  // A browser allows sound only after a touch, and a phone call or another app can interrupt it later.
  function wake() {
    if (!wanted || document.hidden) return;
    try {
      if (!context) {
        context = new AudioContext();
        output = context.createGain();
        output.connect(context.destination);
        update();
      }
      if (context.state !== 'running') context.resume().catch(() => {});
    } catch (_) { /* No audio here: the game is played without music. */ }
  }
  for (const type of ['pointerup', 'touchend', 'click', 'keydown']) window.addEventListener(type, wake, {capture: true, passive: true});
  document.addEventListener('visibilitychange', () => {
    if (!context) return;
    if (document.hidden) context.suspend().catch(() => {}); else wake();
  });
  window.addEventListener('pagehide', () => context?.suspend().catch(() => {}));
  window.addEventListener('pageshow', () => { if (context) wake(); });

  return {
    load(name, data, level, from, to) {
      const track = tracks[name] = {level, from, to, buffer: null, voice: null};
      try {
        const bytes = Uint8Array.from(atob(data), letter => letter.charCodeAt(0));
        new OfflineAudioContext(1, 1, RATE).decodeAudioData(bytes.buffer)
          .then(buffer => { track.buffer = buffer; update(); })
          .catch(error => console.warn('Music could not be decoded:', name, error));
      } catch (error) { console.warn('Music is not available:', error); }
    },
    play(name) {
      if (name === wanted) return;
      wanted = name;
      update();
      if (context) wake();
    },
    // For tests.
    get context() { return context; },
    get output() { return output; },
    state: () => ({wanted, context: context?.state ?? 'none',
      ready: Object.keys(tracks).filter(name => tracks[name].buffer), voices: Object.keys(tracks).filter(name => tracks[name].voice)}),
  };
})();
