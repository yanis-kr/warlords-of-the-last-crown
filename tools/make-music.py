"""Makes the game's two music files (#731) from the CC0 originals listed in assets/music/README.md:

    uv run --no-project --with soundfile --with numpy --with scipy python tools/make-music.py <folder with the originals> [output folder]

Mono, 22050 Hz, 48 kbit/s MP3: small to download and to keep in a phone's memory.
"""
import hashlib
import sys
from math import gcd
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy.signal import resample_poly

RATE = 22050
LOUDNESS = 10 ** (-20 / 20)  # both files are equally loud; scripts/ui/music.gd sets how loud they play
# name: original, its SHA-256, first and last second used, fade-in, fade-out.
# The battle track repeats every 59.43 s (104 beats), from 8.58 to 68.01 s as in music.gd. Just before the repeat it blends
# into the music before 8.58 s, and after it the file goes on with the music after 8.58 s. So both places are the same
# recording, and neither the repeat nor a decoder's small offset can be heard.
LOOPS = {"battle": (8.58, 68.01, 0.25)}
TRACKS = {
    "map": ("Exploration.wav", "99d939b476ebf84a989c1f13f5268d4e0ee0ea9558d9685b459d46c695547a5f", 0.9, 233.0, 0.05, 2.0),
    "battle": ("battle_1.wav", "fd92173a70ef2412db138cb43829d91ed631ea433725e659b09548d39d165169", 0.0, 68.31, 0.01, 0.0),
}


def main(folder: Path, target: Path) -> None:
    target.mkdir(parents=True, exist_ok=True)
    for name, (source, digest, first, last, fade_in, fade_out) in TRACKS.items():
        path = folder / source
        found = hashlib.sha256(path.read_bytes()).hexdigest()
        if found != digest:
            raise SystemExit(f"{source}: not the original that was reviewed ({found})")
        samples, rate = sf.read(path, always_2d=True)
        mono = samples.mean(axis=1)[int(first * rate):int(last * rate)]
        shared = gcd(RATE, rate)
        mono = resample_poly(mono, RATE // shared, rate // shared)
        if name in LOOPS:
            start, end, blend = (int(seconds * RATE) for seconds in LOOPS[name])
            mix = np.linspace(0, 1, blend)
            mono[end - blend:end] = mono[end - blend:end] * np.sqrt(1 - mix) + mono[start - blend:start] * np.sqrt(mix)
            tail = len(mono) - end
            mono[end:] = mono[start:start + tail]
        for seconds, ramp in ((fade_in, slice(None)), (fade_out, slice(None, None, -1))):
            count = int(seconds * RATE)
            if count:
                mono[ramp][:count] *= np.linspace(0, 1, count)
        mono *= LOUDNESS / np.sqrt(np.mean(mono ** 2))
        # Rare peaks above the limit are rounded off instead of cut.
        loud = np.abs(mono) > 0.7
        mono[loud] = np.sign(mono[loud]) * (0.7 + 0.25 * np.tanh((np.abs(mono[loud]) - 0.7) / 0.25))
        out = target / f"{name}.mp3"
        sf.write(out, mono, RATE, format="MP3", subtype="MPEG_LAYER_III", bitrate_mode="CONSTANT", compression_level=0.71)
        print(f"{name}.mp3 {out.stat().st_size} bytes, {len(mono) / RATE:.2f} s, peak {np.abs(mono).max():.2f}, "
              f"{out.stat().st_size * 8 / (len(mono) / RATE) / 1000:.0f} kbit/s, {100 * loud.mean():.3f}% rounded")


main(Path(sys.argv[1]), Path(sys.argv[2]) if len(sys.argv) > 2 else Path(__file__).resolve().parent.parent / "assets" / "music")
