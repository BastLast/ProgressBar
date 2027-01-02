#!/usr/bin/env python3
"""Makes the sounds of the game out of sines and noise, checks them, and copies them for Android.

    python3 sound/make.py          makes the sounds, writes their table in README.md, copies them to res/raw
    python3 sound/make.py --check  only measures the files that are there

Needs numpy. Nothing it makes is recorded nor downloaded. Only the cat is real: see RECORDED, and README.md for
where it comes from. Its files are kept as they are.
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
IPHONE = HERE.parent / "ios/ProgressBar/Resources/Sounds"

# As loud as each other to the ear: the loudest 50 ms of each, A-weighted
LOUDNESS_DB = -20.0
TOLERANCE_DB = 1.5
PEAK_DB = -3.0
MOST_BYTES = 1_600_000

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


def reed(pitch, seconds, levels, attack=0.02, release=0.05, rate=RATE):
    """What is blown or bowed: a note that holds, whose harmonics are as loud as told. The pitch may move."""
    count = int(seconds * rate)
    turns = np.cumsum(np.broadcast_to(pitch, count)) / rate
    note = sum(level * np.sin(2 * np.pi * rank * turns) for rank, level in enumerate(levels, 1))
    t = np.arange(count) / rate
    return note * rise(t, attack) * rise(seconds - t, release)


def level_12_pop():
    # The cork, then all that was behind it
    t = moments(0.24)
    cork = bell(430, 0.1, 0.022, 0.002, ((1, 1.0), (2.1, 0.3)), glide=0.9)
    return mix(0.24, (0, 1, cork), (0.012, 0.35, hiss(0.228, 2500, 8000, 12) * np.exp(-t[:int(0.228 * RATE)] / 0.09)))


def level_13_whistle():
    t = moments(0.85)
    pitch = 1500 + 900 * rise(t, 0.3) + 40 * np.sin(2 * np.pi * 19 * t)
    return reed(pitch, 0.85, (1, 0.25, 0.05), 0.08, 0.15) + 0.25 * hiss(0.85, 2200, 5000, 13) * rise(t, 0.1) * rise(0.85 - t, 0.15)


def level_15_drum():
    t = moments(0.2)
    skin = bell(250, 0.2, 0.042, 0.002, ((1, 0.8), (1.59, 0.6), (2.14, 0.5), (2.9, 0.3)), glide=-0.3)
    return skin + 0.3 * hiss(0.2, 300, 1500, 15) * rise(t, 0.003) * np.exp(-t / 0.02)


def level_15_cymbal():
    t = moments(0.4)
    metal = sum(np.sin(2 * np.pi * pitch * t) for pitch in (3130, 3970, 4710, 5630, 6890)) / 5
    return (hiss(0.4, 3500, 9000, 16) + 0.5 * metal) * rise(t, 0.002) * np.exp(-t / 0.09)


def level_22_accordion():
    # Two reeds that hardly agree, as in a real one
    levels = (1, 0.55, 0.6, 0.3, 0.3, 0.15, 0.12)
    return reed(C5, 0.34, levels, 0.03, 0.12) + 0.8 * reed(C5 * 1.008, 0.34, levels, 0.03, 0.12)


def level_32_bell():
    partials = ((1, 1.0, 0.5), (0.5, 0.5, 0.7), (1.2, 0.6, 0.35), (1.5, 0.4, 0.3), (2, 0.55, 0.25), (2.74, 0.3, 0.14), (4.1, 0.2, 0.06))
    t = moments(1.3)
    return rise(t, 0.002) * sum(level * np.sin(2 * np.pi * 440 * ratio * t) * np.exp(-t / decay) for ratio, level, decay in partials)


def level_37_horn():
    levels = (0.7, 1, 0.8, 0.6, 0.45, 0.3, 0.2)
    honk = lambda seconds: reed(330, seconds, levels, 0.012, 0.03) + reed(415, seconds, levels, 0.012, 0.03)
    return mix(0.42, (0, 1, honk(0.13)), (0.19, 1, honk(0.22)))


def level_52_parrot():
    """Two syllables, hoarse, the second one lower: as long apart as its beak opens."""
    def squawk(seconds, low, high, seed):
        t = moments(seconds)
        pitch = low + (high - low) * np.sin(np.pi * np.clip(t / seconds, 0, 1)) ** 0.7
        throat = 0.6 + 0.4 * np.sin(2 * np.pi * 78 * t)
        return reed(pitch, seconds, (0.5, 1, 0.9, 0.6, 0.35, 0.2), 0.012, 0.05) * throat + 0.5 * hiss(seconds, 1400, 4000, seed) * throat * rise(t, 0.02) * rise(seconds - t, 0.05)
    return mix(0.6, (0, 1, squawk(0.2, 560, 900, 52)), (0.4, 0.75, squawk(0.17, 480, 700, 53)))


def level_58_cuckoo():
    flute = lambda pitch, seconds: reed(pitch, seconds, (1, 0.12, 0.05), 0.025, 0.09)
    return mix(0.56, (0, 1, flute(G5, 0.18)), (0.24, 1, flute(G5 * 2 ** (-4 / 12), 0.3)))


def level_66_spark():
    # A few cracks of the current, closer and closer, over its hum
    t = moments(0.15)
    cracks = sum(np.exp(-np.abs(t - at) / 0.0035) * (t >= at - 0.001) for at in (0.008, 0.05, 0.08, 0.1, 0.113))
    hum = np.sign(np.sin(2 * np.pi * 100 * t)) * 0.5 + 0.5
    return hiss(0.15, 1500, 6000, 66) * (cracks + 0.15 * hum * (1 - t / 0.15)) * rise(t, 0.002)


def level_78_bray():
    """In, high and squeaky, then out, low and hoarse."""
    def breath(seconds, low, high, seed):
        t = moments(seconds)
        throat = 0.55 + 0.45 * np.sin(2 * np.pi * 62 * t)
        note = reed(low + (high - low) * t / seconds, seconds, (0.5, 1, 0.9, 0.8, 0.5, 0.35, 0.2), 0.01, 0.03)
        return note * throat + 0.5 * hiss(seconds, 900, 3000, seed) * throat * rise(t, 0.01) * rise(seconds - t, 0.03)
    return mix(0.25, (0, 0.8, breath(0.09, 480, 700, 78)), (0.1, 1, breath(0.15, 330, 215, 79)))


def level_84_tune():
    t = moments(0.42)
    pitch = np.where(t < 0.2, 1175 + 225 * rise(t, 0.08), 1400 - 153 * rise(t - 0.2, 0.06)) + 12 * np.sin(2 * np.pi * 6 * t)
    return reed(pitch, 0.42, (1, 0.05), 0.04, 0.1) + 0.05 * hiss(0.42, 1000, 2500, 84) * rise(t, 0.05) * rise(0.42 - t, 0.1)


def level_8_trombone():
    # Goes round: a whole number of turns of everything in it, at 22.05 kHz
    turns, count = 120, 120 * 95
    way = 2 * np.pi * np.arange(count) / count
    levels = (0.45, 0.8, 1, 0.9, 0.7, 0.5, 0.36, 0.25, 0.16, 0.1)
    sound = sum(level * np.sin(rank * (turns * way + 0.05 * np.sin(3 * way))) for rank, level in enumerate(levels, 1)) * (1 + 0.06 * np.sin(3 * way))
    # From where it moves the least
    return np.roll(sound, -int(np.abs(sound).argmax()))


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
    (level_12_pop, 0.6, "12 : le bouchon saute"),
    (level_13_whistle, 0.4, "13 : la bouilloire siffle"),
    (level_15_drum, 0.6, "15 : le tambour ; 17 : les haut-parleurs de la radio"),
    (level_15_cymbal, 0.4, "15 : la cymbale"),
    (level_22_accordion, 0.35, "22 : l'accordéon, une note à chaque fois qu'il en sort une"),
    (level_32_bell, 0.7, "32 : la cloche, quand on la frappe"),
    (level_37_horn, 0.4, "37 : la camionnette klaxonne"),
    (level_52_parrot, 0.45, "52 : le perroquet dit le nombre"),
    (level_58_cuckoo, 0.55, "58 : le coucou chante la bonne heure"),
    (level_66_spark, 0.3, "66 : l'enseigne grésille"),
    (level_78_bray, 0.4, "78 : la mule brait, quand on la touche ou qu'elle recule"),
    (level_84_tune, 0.3, "84 : le naufragé sifflote"),
]

# Made as well, but to go round
LOOPS = [
    (level_8_trombone, 0.4, "8 : le trombone, tant qu'on tient sa coulisse ; plus elle est longue, plus il est grave, en boucle"),
]

# A real cat, in loops: the file, its volume, when it is heard. The second one is by nature 6 dB louder to the ear
RECORDED = [
    ("level_97_purr_sleepy", 1.0, "97 : le chat endormi ronronne sous la caresse, en boucle"),
    ("level_97_purr_active", 0.7, "97 : il ronronne de plus belle avant de rouler sur le dos, en boucle"),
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


def finish(sound):
    """The same loudness for all, no click at the end, and nothing the loudspeaker cannot move with."""
    sound = sound - sound.mean() * np.hanning(len(sound)) * 2
    fade = min(len(sound) // 4, int(0.03 * RATE))
    sound[-fade:] *= 0.5 + 0.5 * np.cos(np.linspace(0, np.pi, fade))
    sound[0] = 0
    sound *= 10 ** ((LOUDNESS_DB - loudness(sound)) / 20)
    return sound


def write(name, sound, rate=RATE):
    with wave.open(str(HERE / f"{name}.wav"), "wb") as file:
        file.setparams((1, 2, rate, 0, "NONE", ""))
        file.writeframes(np.round(sound * 32767).clip(-32768, 32767).astype("<i2").tobytes())


def measure(name):
    """What a file is worth, and what is wrong with it."""
    with wave.open(str(HERE / f"{name}.wav")) as file:
        shape = file.getnchannels(), file.getsampwidth(), file.getframerate()
        sound = np.frombuffer(file.readframes(file.getnframes()), "<i2") / 32768
    peak, loud = decibels(np.abs(sound).max()), loudness(sound)
    ends = max(np.abs(sound[:4]).max(), np.abs(sound[-44:]).max()) / np.abs(sound).max()
    wrong = [text for text, bad in (
        ("not mono 16 bits 44.1 kHz", shape != (1, 2, RATE)),
        (f"peak {peak:.1f} dB", peak > PEAK_DB),
        (f"loudness {loud:.1f} dB", abs(loud - LOUDNESS_DB) > TOLERANCE_DB),
        (f"clicks at an end ({ends:.3f})", ends > 0.02),
        (f"offset {sound.mean():.4f}", abs(sound.mean()) > 0.005),
    ) if bad]
    return len(sound) / RATE, peak, loud, ends, wrong


def measure_loop(name):
    """What a recording is worth, and whether its end leads to its beginning."""
    with wave.open(str(HERE / f"{name}.wav")) as file:
        shape = file.getnchannels(), file.getsampwidth(), file.getframerate()
        sound = np.frombuffer(file.readframes(file.getnframes()), "<i2") / 32768
    peak = decibels(np.abs(sound).max())
    # The step from the last point to the first, against those of the sound itself
    join = abs(sound[0] - sound[-1]) / np.quantile(np.abs(np.diff(sound)), 0.99)
    wrong = [text for text, bad in (
        ("not mono 16 bits 22.05 kHz", shape != (1, 2, RATE // 2)),
        (f"peak {peak:.1f} dB", peak > -1),
        (f"clicks where it loops ({join:.3f})", join > 1),
    ) if bad]
    return len(sound) / shape[2], peak, join, wrong


def main():
    kept = {name for name, _, _ in RECORDED}
    if "--check" not in sys.argv:
        for old in [*(path for path in HERE.glob("*.wav") if path.stem not in kept), *RAW.glob("*.wav")]:
            old.unlink()
        for make, _, _ in SOUNDS:
            write(make.__name__, finish(make()))
        for make, _, _ in LOOPS:
            sound = make()
            write(make.__name__, sound * 10 ** ((LOUDNESS_DB - loudness(np.repeat(sound, 2))) / 20), RATE // 2)

    rows, failed = [], False
    for make, volume, use in SOUNDS:
        name = make.__name__
        seconds, peak, loud, ends, wrong = measure(name)
        failed |= bool(wrong)
        print(f"{name:16} {seconds * 1000:4.0f} ms  peak {peak:6.1f} dB  loudness {loud:6.1f} dB  ends {ends:.4f}  {'; '.join(wrong) or 'ok'}")
        rows.append(f"| `{name}` | {use} | {volume:g} | {seconds * 1000:.0f} ms | {peak:.1f} dB |")
    for name, volume, use in [*((make.__name__, volume, use) for make, volume, use in LOOPS), *RECORDED]:
        seconds, peak, join, wrong = measure_loop(name)
        failed |= bool(wrong)
        print(f"{name:20} {seconds * 1000:4.0f} ms  peak {peak:6.1f} dB  join {join:.4f}  {'; '.join(wrong) or 'ok'}")
        rows.append(f"| `{name}` | {use} | {volume:g} | {seconds * 1000:.0f} ms | {peak:.1f} dB |")
    size = sum(path.stat().st_size for path in HERE.glob("*.wav"))
    print(f"{len(rows)} sounds, {size} bytes")
    # Android repeats the volumes: they have to be the same
    code = (HERE.parent / "app/src/main/java/com/bastlast/progressbar/Sounds.kt").read_text()
    played = {name: float(volume) for name, volume in re.findall(r"R\.raw\.(\w+), ([\d.]+)f", code)}
    if played != {make.__name__: volume for make, volume, _ in SOUNDS + LOOPS} | {name: volume for name, volume, _ in RECORDED}:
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
            shutil.copy(path, IPHONE)


if __name__ == "__main__":
    main()
