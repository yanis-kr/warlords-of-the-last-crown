// Plays the background music (#731) for scripts/ui/music.gd. The browser decodes the files outside the game's thread
// and repeats them by itself, so a slow frame of the game cannot be heard.
window.wotlcMusic = (() => {
  const RATE = 22050; // the files' own rate; decoding at the device's rate would double the memory
  const FADE = 0.4;   // time constant in seconds: most of a change is over in about one second
  const tracks = {};
  let context = null, output = null, wanted = '', unlocked = false, ending = 0;

  function begin(track) {
    const source = context.createBufferSource(), gain = context.createGain();
    source.buffer = track.buffer;
    source.loop = true;
    source.loopStart = track.from;
    source.loopEnd = track.to;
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
  const rest = () => context.suspend().catch(() => {});
  // A browser allows sound only after a touch, and a phone call or another app can interrupt it later. The first touch
  // opens the audio even while music is off: the game asks for music after the touch, which would be too late.
  function wake() {
    if (document.hidden || (unlocked && !wanted)) return;
    try {
      if (!context) {
        context = new AudioContext();
        output = context.createGain();
        output.connect(context.destination);
        update();
      }
      // Also when it seems to be running: a suspend from leaving the page may still be on its way.
      // Not every event may open the audio, so with music off it goes on trying until one did.
      // The answer can come after the same touch turned the music off; then the fade has to finish first.
      const quiet = !wanted;
      context.resume().then(() => { unlocked = true; if (quiet && !wanted) rest(); }).catch(() => {});
    } catch (_) { /* No audio here: the game is played without music. */ }
  }
  for (const type of ['pointerup', 'touchend', 'click', 'keydown']) window.addEventListener(type, wake, {capture: true, passive: true});
  document.addEventListener('visibilitychange', () => {
    if (!context) return;
    if (document.hidden) rest(); else wake();
  });
  window.addEventListener('pagehide', () => { if (context) rest(); });
  window.addEventListener('pageshow', () => { if (context) wake(); });

  return {
    load(name, data, level, from, to) {
      const track = tracks[name] = {level, from, to, buffer: null, voice: null};
      try {
        const text = atob(data), bytes = new Uint8Array(text.length);
        for (let i = 0; i < text.length; i++) bytes[i] = text.charCodeAt(i);
        new OfflineAudioContext(1, 1, RATE).decodeAudioData(bytes.buffer)
          .then(buffer => { track.buffer = buffer; update(); })
          .catch(error => console.warn('Music could not be decoded:', name, error));
      } catch (error) { console.warn('Music is not available:', error); }
    },
    play(name) {
      if (name === wanted) return;
      wanted = name;
      update();
      if (!context) return;
      clearTimeout(ending);
      if (wanted) wake();
      else ending = setTimeout(rest, FADE * 8000); // after the fade
    },
    // For tests.
    get context() { return context; },
    get output() { return output; },
    state: () => ({wanted, context: context?.state ?? 'none',
      ready: Object.keys(tracks).filter(name => tracks[name].buffer), voices: Object.keys(tracks).filter(name => tracks[name].voice)}),
  };
})();
