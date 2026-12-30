"""Makes original sound effects from code. Needs Python 3.9+; no packages.

    python tools/audio/sfx.py list
    python tools/audio/sfx.py coin build/audio/coin.wav
    python tools/audio/sfx.py coin build/audio/coin.wav --seed 7 --pitch 1.2
    python tools/audio/sfx.py all build/audio

Give an .ogg name to compress with ffmpeg if it is installed. Each seed gives a
slightly different take: use three or four takes of any sound heard often.

Good for interface sounds and simple effects. For music, voices and rich
ambience, use Roblox's licensed library in the Creator Store instead.
"""

import argparse
import math
import os
import random
import shutil
import struct
import subprocess
import sys
import tempfile
import wave

RATE = 44_100
PEAK = 0.7  # Leaves headroom so several sounds can overlap without clipping.


def envelope(t, attack, length, curve=3.0):
    """Quick rise, then a natural fall to silence at `length`."""
    if t < attack:
        return t / attack
    left = 1 - (t - attack) / max(1e-6, length - attack)
    return max(0.0, left) ** curve


def tone(length, start, end=None, shape="sine", attack=0.004, curve=3.0, vibrato=0.0):
    """One note that may slide from `start` to `end` hertz."""
    end = end or start
    samples, phase = [], 0.0
    for index in range(int(length * RATE)):
        t = index / RATE
        frequency = start * (end / start) ** (t / length)
        frequency *= 1 + vibrato * math.sin(2 * math.pi * 6 * t)
        phase += frequency / RATE
        turn = phase % 1
        value = {
            "sine": math.sin(2 * math.pi * phase),
            "triangle": 4 * abs(turn - 0.5) - 1,
            # Few harmonics, so it never aliases into harshness.
            "soft": sum(math.sin(2 * math.pi * phase * n) / n**1.6 for n in (1, 2, 3, 4)) * 0.7,
        }[shape]
        samples.append(value * envelope(t, attack, length, curve))
    return samples


def noise(rng, length, low, high=None, attack=0.002, curve=3.0):
    """Filtered noise whose brightness slides from `low` to `high` hertz."""
    high = high or low
    samples, level, smooth = [], 0.0, 0.0
    for index in range(int(length * RATE)):
        t = index / RATE
        cutoff = low * (high / low) ** (t / length)
        mix = 1 - math.exp(-2 * math.pi * cutoff / RATE)
        level += mix * (rng.uniform(-1, 1) - level)
        smooth += mix * (level - smooth)
        samples.append(smooth * envelope(t, attack, length, curve))
    peak = max(map(abs, samples)) or 1
    return [value / peak for value in samples]


def mix(*layers):
    """Layers are (samples, start time, volume)."""
    total = max(int(start * RATE) + len(samples) for samples, start, _ in layers)
    output = [0.0] * total
    for samples, start, volume in layers:
        offset = int(start * RATE)
        for index, value in enumerate(samples):
            output[offset + index] += value * volume
    return output


def click(rng, p):
    return mix((tone(0.05, 1400 * p, 900 * p, "triangle", 0.001), 0, 0.8), (noise(rng, 0.02, 5000), 0, 0.2))


def hover(rng, p):
    return tone(0.04, 1900 * p, 2100 * p, "sine", 0.004)


def coin(rng, p):
    return mix(
        (tone(0.09, 988 * p, shape="soft"), 0, 0.7),
        (tone(0.42, 1319 * p, shape="soft", curve=4), 0.07, 0.9),
        (tone(0.3, 2637 * p, curve=5), 0.07, 0.25),
    )


def success(rng, p):
    notes = [523, 659, 784, 1047]
    return mix(*[(tone(0.5, note * p, shape="soft", curve=3.5), step * 0.09, 0.7) for step, note in enumerate(notes)])


def error(rng, p):
    return mix((tone(0.12, 220 * p, 196 * p, "soft"), 0, 0.8), (tone(0.2, 175 * p, 155 * p, "soft"), 0.13, 0.9))


def ignite(rng, p):
    return mix(
        (noise(rng, 0.9, 300 * p, 2600 * p, attack=0.18, curve=2), 0, 0.8),
        (tone(0.8, 90 * p, 180 * p, "soft", attack=0.1, curve=2), 0, 0.5),
        (noise(rng, 0.12, 6000), 0, 0.4),
    )


def spark(rng, p):
    ticks = [(noise(rng, 0.015, 7000), rng.uniform(0, 0.22), rng.uniform(0.3, 0.7)) for _ in range(7)]
    return mix((tone(0.28, 700 * p, 1500 * p, "triangle", 0.01, 4), 0, 0.5), *ticks)


def whoosh(rng, p):
    rise = noise(rng, 0.18, 400 * p, 2400 * p, attack=0.17, curve=1)
    fall = noise(rng, 0.25, 2400 * p, 350 * p, attack=0.001, curve=2)
    return mix((rise, 0, 0.8), (fall, 0.17, 0.8))


def impact(rng, p):
    return mix((tone(0.32, 160 * p, 48 * p, "sine", 0.001, 4), 0, 1), (noise(rng, 0.1, 1800 * p), 0, 0.6))


def footstep(rng, p):
    p *= rng.uniform(0.9, 1.1)
    return mix((noise(rng, 0.09, 900 * p, 300 * p), 0, 0.8), (tone(0.06, 110 * p, 70 * p), 0, 0.5))


def level_up(rng, p):
    chord = [(523, 0), (659, 0.1), (784, 0.2), (1047, 0.32), (1319, 0.32), (1568, 0.32)]
    return mix(
        *[(tone(1.0, note * p, shape="soft", curve=2.5, vibrato=0.004), start, 0.45) for note, start in chord],
        (noise(rng, 0.8, 3000, 9000, attack=0.3), 0.3, 0.12),
    )


SOUNDS = {
    function.__name__: function
    for function in (click, hover, coin, success, error, ignite, spark, whoosh, impact, footstep, level_up)
}


def write_wav(path, samples):
    peak = max(map(abs, samples)) or 1
    fade = int(0.004 * RATE)
    frames = bytearray()
    for index, value in enumerate(samples):
        edge = min(1.0, (len(samples) - 1 - index) / fade)  # A hard stop would click.
        frames += struct.pack("<h", int(value / peak * PEAK * edge * 32767))
    with wave.open(path, "wb") as file:
        file.setnchannels(1)  # Mono, so Roblox can place it in 3D.
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(bytes(frames))


def make(name, path, seed, pitch):
    os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
    samples = SOUNDS[name](random.Random(f"{name}-{seed}"), pitch)
    if path.endswith(".wav"):
        write_wav(path, samples)
    elif path.endswith(".ogg"):
        if not shutil.which("ffmpeg"):
            sys.exit("Writing .ogg needs ffmpeg. Use a .wav name instead; Roblox accepts both.")
        with tempfile.TemporaryDirectory() as folder:
            draft = os.path.join(folder, "draft.wav")
            write_wav(draft, samples)
            subprocess.run(
                ["ffmpeg", "-y", "-loglevel", "error", "-i", draft, "-c:a", "libvorbis", "-q:a", "5", path], check=True
            )
    else:
        sys.exit("Use a name ending in .wav or .ogg.")
    print(f"{path}: {len(samples) / RATE:.2f}s")


def main():
    parser = argparse.ArgumentParser(description="Makes original sound effects.")
    parser.add_argument("sound", choices=[*SOUNDS, "all", "list"])
    parser.add_argument("output", nargs="?")
    parser.add_argument("--seed", type=int, default=1)
    parser.add_argument("--pitch", type=float, default=1.0)
    options = parser.parse_args()

    if options.sound == "list":
        print("\n".join(SOUNDS))
        return
    if options.output is None:
        parser.error("say where to write the sound")
    if not 0.25 <= options.pitch <= 4:
        parser.error("--pitch must be between 0.25 and 4")
    if options.sound == "all":
        for name in SOUNDS:
            make(name, os.path.join(options.output, f"{name}.wav"), options.seed, options.pitch)
    else:
        make(options.sound, options.output, options.seed, options.pitch)


if __name__ == "__main__":
    main()
