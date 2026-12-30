#!/usr/bin/env python3
"""Makes every sound of the game out of sines and noise, checks them, and copies them for Android.

    python3 sound/make.py          makes the sounds, writes their table in README.md, copies them to res/raw
    python3 sound/make.py --check  only measures the files that are there

Needs numpy. Nothing is recorded nor downloaded: the sounds belong to the game.
"""
import re
import shutil
import sys
import wave
from pathlib import Path

import numpy as np

RATE = 44_100
HERE = Path(__file__).resolve().parent
RAW = HERE.parent / "app/src/main/res/raw"

# As loud as each other to the ear: the loudest 50 ms of each, A-weighted
LOUDNESS_DB = -20.0
TOLERANCE_DB = 1.5
PEAK_DB = -3.0
MOST_BYTES = 550_000

C5, E5, G5, A5, C6, D6, E6, G6, C7 = 523.25, 659.26, 783.99, 880.0, 1046.5, 1174.66, 1318.51, 1567.98, 2093.0


def moments(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def bell(pitch, seconds, decay, attack=0.004, harmonics=((1, 1.0), (2, 0.22), (3, 0.06)), glide=0.0):
    """A round note, like a mallet on wood; its harmonics die sooner. It ends [glide] octaves higher."""
    t = moments(seconds)
    turns = np.cumsum(pitch * 2 ** (glide * t / seconds)) / RATE
    note = sum(level * np.sin(2 * np.pi * rank * turns) * np.exp(-t * rank / decay) for rank, level in harmonics)
    return note * rise(t, attack)


def rise(t, seconds):
    return 0.5 - 0.5 * np.cos(np.pi * np.clip(t / seconds, 0, 1))


def hiss(seconds, low, high, seed):
    """Noise between two pitches, without a hard edge at either."""
    count = int(seconds * RATE)
    spectrum = np.fft.rfft(np.random.default_rng(seed).standard_normal(count))
    pitch = np.maximum(np.fft.rfftfreq(count, 1 / RATE), 1)
    noise = np.fft.irfft(spectrum / (1 + (low / pitch) ** 4) / (1 + (pitch / high) ** 4), count)
    return noise / np.abs(noise).max()


def mix(seconds, *parts):
    """Lays sounds over one another, each a (start, volume, sound)."""
    whole = np.zeros(int(seconds * RATE))
    for start, volume, sound in parts:
        first = int(start * RATE)
        kept = sound[: len(whole) - first]
        whole[first:first + len(kept)] += volume * kept
    return whole


def press():
    return bell(420, 0.05, 0.012, 0.003, ((1, 1.0), (2.7, 0.15)), glide=-0.4)


def step():
    # Do, at the bottom of the scale it climbs: see README.md
    return bell(C5, 0.16, 0.05)


def win():
    return mix(0.53, (0, 0.75, bell(C6, 0.53, 0.12)), (0.07, 0.6, bell(E6, 0.46, 0.12)),
               (0.14, 0.6, bell(G6, 0.39, 0.12)), (0.14, 0.45, bell(C5, 0.39, 0.14)))


def fail():
    return mix(0.2, (0, 0.8, bell(330, 0.12, 0.05, glide=-0.15)), (0.09, 1, bell(262, 0.11, 0.05, glide=-0.35)))


def skip():
    return mix(0.18, (0, 0.8, bell(G5, 0.1, 0.035)), (0.07, 0.9, bell(C6, 0.11, 0.04, glide=0.25)))


def token():
    metal = ((1, 1.0), (2.76, 0.18), (5.4, 0.04))
    return mix(0.24, (0, 0.7, bell(E6, 0.12, 0.04, 0.002, metal)), (0.07, 1, bell(A5 * 2, 0.17, 0.055, 0.002, metal)))


def achievement():
    notes = ((0, G5), (0.07, C6), (0.14, E6), (0.21, G6))
    return mix(0.48, *((start, 0.7, bell(pitch, 0.48 - start, 0.1)) for start, pitch in notes),
               (0.21, 0.5, bell(C6, 0.27, 0.11)), (0.21, 0.12, bell(C7, 0.27, 0.08)))


def hint():
    return mix(0.2, (0, 0.8, bell(A5, 0.12, 0.05, 0.012)), (0.09, 0.8, bell(D6, 0.11, 0.05, 0.012)))


def menu():
    return bell(G5, 0.06, 0.016, 0.003, ((1, 1.0), (2, 0.12)))


def level_38_knock():
    wood = ((1, 0.8), (1.6, 0.7), (2.9, 0.6), (4.3, 0.3))
    t = moments(0.02)
    knuckle = hiss(0.02, 500, 2000, 38) * rise(t, 0.002) * (1 - t / 0.02) ** 2
    return mix(0.12, (0, 1, bell(210, 0.12, 0.045, 0.002, wood, glide=-0.15)), (0, 0.25, knuckle))


def level_43_slice():
    t = moments(0.11)
    swish = hiss(0.11, 1800, 5500, 43) * np.sin(np.pi * np.clip(t / 0.095, 0, 1)) ** 2
    return swish + mix(0.11, (0.07, 0.5, bell(1700, 0.04, 0.01, 0.002)))


def level_53_drop():
    return bell(700, 0.1, 0.03, 0.004, ((1, 1.0), (2, 0.08)), glide=1.1)


def level_60_net():
    t = moments(0.17)
    net = hiss(0.17, 1200, 4000, 60) * np.sin(np.pi * np.clip(t / 0.14, 0, 1)) ** 2 * (0.6 + 0.4 * np.sin(2 * np.pi * 34 * t))
    return 0.8 * net + mix(0.17, (0.02, 0.5, bell(G5, 0.15, 0.05)))


def level_61_ring():
    # Two small bells struck in turn
    strikes = 6
    every = 0.036
    return mix(0.28, *((i * every, 0.6, bell((A5, C6)[i % 2], 0.28 - i * every, 0.04, 0.003, ((1, 1.0), (2.4, 0.2)))) for i in range(strikes)))


def level_63_peel():
    t = moments(0.17)
    crackle = 0.55 + 0.45 * np.sin(2 * np.pi * (45 * t + 160 * t ** 2))
    return hiss(0.17, 900, 3800, 63) * crackle * np.sin(np.pi * t / 0.17) ** 1.5


def level_65_click():
    return mix(0.045, (0, 1, bell(1500, 0.02, 0.004, 0.001)), (0.02, 0.6, bell(1100, 0.025, 0.005, 0.001)))


def purr(depth=1.0, air=0.12, soft=900):
    """A cat breathing out, then in: a loop. Each beat of its throat is a dull thud, never twice the same.

    [depth] lowers the thuds, [air] is the breath around them, and nothing sharp is left above [soft].
    """
    out, back, chance = 1.5, 1.1, np.random.default_rng(97)
    count = int((out + back) * RATE)
    whole = np.zeros(count)
    # 25 beats a second going out, a little faster, higher and weaker coming back
    breaths = ((0, out, 37, 1.0, 1.0), (out, back, 30, 1.1, 0.62))
    for start, length, beats, higher, strength in breaths:
        for beat in range(beats):
            share = (beat + 0.5) / beats
            level = strength * (0.3 + 0.7 * np.sin(np.pi * share) ** 0.7) * chance.uniform(0.85, 1.1)
            at = start + (share + chance.normal(0, 0.03) / beats) * length
            t = moments(0.075)
            thud = sum(part * np.sin(2 * np.pi * pitch * higher / depth * chance.uniform(0.97, 1.03) * t) * np.exp(-t / fall)
                       for pitch, part, fall in ((120, 0.3, 0.018), (225, 0.9, 0.015), (350, 1.0, 0.012), (540, 0.65, 0.009)))
            thud = thud * rise(t, 0.007) * (1 - rise(t - 0.045, 0.03))
            # What goes past the end belongs to the beginning
            np.add.at(whole, (int(at * RATE) + np.arange(len(t))) % count, level * thud)
    t = moments(out + back)[:count]
    breath = np.where(t < out, np.sin(np.pi * t / out), 0.8 * np.sin(np.pi * (t - out) / back)) ** 2
    # The strongest beats are held back rather than cut: a small loudspeaker would rattle
    whole = np.tanh(1.6 * whole / np.abs(whole).max()) + air * hiss(count / RATE, 250, 900, 97) * (0.3 + 0.7 * breath)
    # Rounded as a whole, turning round the loop: nothing is cut at its ends
    pitch = np.fft.rfftfreq(count, 1 / RATE)
    return np.fft.irfft(np.fft.rfft(whole) / (1 + (pitch / soft) ** 4), count)


def level_97_purr():
    return purr()


# Played round and round: their end leads to their beginning instead of falling silent
LOOPS = {"level_97_purr"}

# In the order of the table: the sound, the volume it is played at, when it is heard
SOUNDS = [
    (press, 0.35, "Le doigt se pose sur un bouton d'un niveau"),
    (step, 0.5, "La barre avance ; plus elle est pleine, plus il est aigu"),
    (win, 0.7, "La barre est pleine"),
    (fail, 0.5, "La barre se vide ou se secoue : une erreur"),
    (skip, 0.5, "Un niveau est passé"),
    (token, 0.6, "Un jeton est gagné ou rendu"),
    (achievement, 0.7, "Un succès, ou la fin du jeu"),
    (hint, 0.45, "Un indice s'affiche"),
    (menu, 0.35, "Le doigt se pose sur un bouton, hors des niveaux"),
    (level_38_knock, 0.7, "38 : le jeu toque à la porte, trois fois"),
    (level_43_slice, 0.5, "43 : la barre est tranchée"),
    (level_53_drop, 0.4, "53 : l'eau monte, à la place de `step`, à la même hauteur que lui"),
    (level_60_net, 0.55, "60 : la balle passe dans le panier, à la place de `step`"),
    (level_61_ring, 0.45, "61 : le téléphone sonne ; coupé dès que le capteur est couvert"),
    (level_63_peel, 0.45, "63 : l'autocollant se décolle"),
    (level_65_click, 0.5, "65 : la souris clique"),
    (level_97_purr, 0.6, "97 : le chat ronronne sous la caresse, en boucle, de plus en plus fort"),
]


def loudness(sound):
    """The loudest 50 ms in dB, weighted as the ear hears quiet sounds (curve A)."""
    padded = np.concatenate([sound, np.zeros(RATE // 5)])
    f2 = np.fft.rfftfreq(len(padded), 1 / RATE) ** 2
    curve = 1.2589 * 12194 ** 2 * f2 ** 2 / ((f2 + 20.6 ** 2) * np.sqrt((f2 + 107.7 ** 2) * (f2 + 737.9 ** 2)) * (f2 + 12194 ** 2))
    heard = np.fft.irfft(np.fft.rfft(padded) * curve, len(padded)) ** 2
    window = RATE // 20
    sums = np.concatenate([[0], np.cumsum(heard)])
    return 10 * np.log10((sums[window:] - sums[:-window]).max() / window)


def decibels(value):
    return 20 * np.log10(max(value, 1e-9))


def finish(sound, is_loop=False):
    """The same loudness for all, no click at the end, and nothing the loudspeaker cannot move with."""
    if is_loop:
        sound = sound - sound.mean()
    else:
        sound = sound - sound.mean() * np.hanning(len(sound)) * 2
        fade = min(len(sound) // 4, int(0.03 * RATE))
        sound[-fade:] *= 0.5 + 0.5 * np.cos(np.linspace(0, np.pi, fade))
        sound[0] = 0
    sound *= 10 ** ((LOUDNESS_DB - loudness(sound)) / 20)
    return sound


def write(name, sound):
    with wave.open(str(HERE / f"{name}.wav"), "wb") as file:
        file.setparams((1, 2, RATE, 0, "NONE", ""))
        file.writeframes(np.round(sound * 32767).clip(-32768, 32767).astype("<i2").tobytes())


def measure(name):
    """What a file is worth, and what is wrong with it."""
    with wave.open(str(HERE / f"{name}.wav")) as file:
        shape = file.getnchannels(), file.getsampwidth(), file.getframerate()
        sound = np.frombuffer(file.readframes(file.getnframes()), "<i2") / 32768
    peak, loud = decibels(np.abs(sound).max()), loudness(sound)
    if name in LOOPS:
        # How much sharper the bend is where the loop closes than the sharpest one inside
        bends = np.abs(np.diff(sound, 2))
        ends = max(0.0, np.abs(np.diff(np.concatenate([sound[-3:], sound[:3]]), 2)).max() / bends.max() - 1)
    else:
        ends = max(np.abs(sound[:4]).max(), np.abs(sound[-44:]).max()) / np.abs(sound).max()
    wrong = [text for text, bad in (
        ("not mono 16 bits 44.1 kHz", shape != (1, 2, RATE)),
        (f"peak {peak:.1f} dB", peak > PEAK_DB),
        (f"loudness {loud:.1f} dB", abs(loud - LOUDNESS_DB) > TOLERANCE_DB),
        (f"clicks at an end ({ends:.3f})", ends > 0.02),
        (f"offset {sound.mean():.4f}", abs(sound.mean()) > 0.005),
    ) if bad]
    return len(sound) / RATE, peak, loud, ends, wrong


def main():
    if "--check" not in sys.argv:
        for old in [*HERE.glob("*.wav"), *RAW.glob("*.wav")]:
            old.unlink()
        for make, _, _ in SOUNDS:
            write(make.__name__, finish(make(), make.__name__ in LOOPS))

    rows, failed = [], False
    for make, volume, use in SOUNDS:
        name = make.__name__
        seconds, peak, loud, ends, wrong = measure(name)
        failed |= bool(wrong)
        print(f"{name:16} {seconds * 1000:4.0f} ms  peak {peak:6.1f} dB  loudness {loud:6.1f} dB  ends {ends:.4f}  {'; '.join(wrong) or 'ok'}")
        rows.append(f"| `{name}` | {use} | {volume:g} | {seconds * 1000:.0f} ms | {peak:.1f} dB |")
    size = sum(path.stat().st_size for path in HERE.glob("*.wav"))
    print(f"{len(rows)} sounds, {size} bytes")
    # Android repeats the volumes: they have to be the same
    code = (HERE.parent / "app/src/main/java/com/bastlast/progressbar/Sounds.kt").read_text()
    played = {name: float(volume) for name, volume in re.findall(r"R\.raw\.(\w+), ([\d.]+)f", code)}
    if played != {make.__name__: volume for make, volume, _ in SOUNDS}:
        sys.exit("Sounds.kt does not play these sounds at these volumes")
    if failed or size > MOST_BYTES:
        sys.exit("Some sounds are not right")

    if "--check" not in sys.argv:
        readme = HERE / "README.md"
        table = "\n".join(["| Son | Quand | Volume | Durée | Crête |", "| --- | --- | --- | --- | --- |", *rows])
        readme.write_text(re.sub(r"(<!-- table -->\n).*?(<!-- /table -->)", lambda m: m[1] + table + "\n" + m[2], readme.read_text(), flags=re.S))
        RAW.mkdir(exist_ok=True)
        for path in HERE.glob("*.wav"):
            shutil.copy(path, RAW)


if __name__ == "__main__":
    main()
