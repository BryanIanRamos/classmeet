"""Makes the games' sound effects: `python tool/make_sounds.py [name ...]`.

Every sound is synthesized here from sine waves and noise, so they are
ClassMeet's own: nothing is sampled or downloaded. The noise is seeded per
sound, so a run always writes the same files. Needs numpy.

Output: assets/sounds/<name>.wav, 44.1 kHz mono 16-bit (listed in
lib/core/assets/app_sounds.dart). Phone speakers play little under 400 Hz,
so the hits start higher than they sound and loudness is measured above it.
"""

import sys
import wave
import zlib
from pathlib import Path

import numpy as np

RATE = 44100
OUT = Path(__file__).resolve().parent.parent / "assets" / "sounds"

# The tunes stay in C major, so sounds that overlap agree.
NOTES = {n: i for i, n in enumerate(
    ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"])}


def hz(note):
    """The frequency of a note such as "C5" or "F#4"."""
    return 440.0 * 2 ** ((NOTES[note[:-1]] + 12 * (int(note[-1]) - 4) - 9) / 12)


def times(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def decay(t, half, attack=0.003):
    """A quick rise, then down by half every [half] seconds."""
    return np.minimum(t / attack, 1.0) * 0.5 ** (t / half)


def swell(t, seconds):
    """Up and down once, for whooshes."""
    return np.sin(np.pi * np.clip(t / seconds, 0, 1)) ** 2


def sweep(t, start, end, bend=1.0):
    """A sine gliding from [start] to [end] Hz over [t]."""
    x = (t / t[-1]) ** bend
    return np.sin(2 * np.pi * np.cumsum(start * (end / start) ** x) / RATE)


def mallet(note, seconds=0.6, half=0.09):
    """A soft marimba note: warm body, short bright strike."""
    t, f = times(seconds), hz(note)
    return (np.sin(2 * np.pi * f * t) * decay(t, half)
            + 0.35 * np.sin(2 * np.pi * 2 * f * t) * decay(t, half * 0.6)
            + 0.22 * np.sin(2 * np.pi * 3.98 * f * t) * decay(t, half * 0.25))


def bell(note, seconds=1.0, half=0.16):
    """A small bright bell."""
    t, f = times(seconds), hz(note)
    parts = [(1, 1, 1), (2.0, 0.4, 0.7), (2.76, 0.25, 0.45), (5.4, 0.12, 0.2)]
    return sum(a * np.sin(2 * np.pi * f * m * t) * decay(t, half * h)
               for m, a, h in parts)


def brass(note, seconds, half=0.5):
    """A rounded horn: many harmonics that open and close."""
    t, f = times(seconds), hz(note)
    vibrato = 0.004 * np.sin(2 * np.pi * 5.5 * t) * np.minimum(t / 0.3, 1)
    phase = 2 * np.pi * np.cumsum(f * (1 + vibrato)) / RATE
    wave_ = sum(np.sin(k * phase) / k ** 1.4 * decay(t, half / k ** 0.5, 0.02)
                for k in range(1, 9))
    return wave_ * np.minimum((seconds - t) / 0.04, 1)


def noise(rng, seconds, low, high):
    """Noise between [low] and [high] Hz, with soft edges."""
    n = int(RATE * seconds)
    spectrum = np.fft.rfft(rng.standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / RATE)
    spectrum *= 1 / (1 + (low / np.maximum(f, 1)) ** 4) / (1 + (f / high) ** 4)
    out = np.fft.irfft(spectrum, n)
    return out / np.abs(out).max()


def mix(*parts):
    """Lays (start seconds, volume, sound) parts over each other."""
    end = max(int(RATE * at) + len(s) for at, _, s in parts)
    out = np.zeros(end)
    for at, volume, s in parts:
        i = int(RATE * at)
        out[i:i + len(s)] += volume * s
    return out


def echo(sound, delay=0.09, level=0.25, times_=3):
    return mix(*[(delay * i, level ** i if i else 1.0, sound)
                 for i in range(times_)])


def thump(rng, start, end, seconds, half, click=0.5):
    """A cartoon punch: a falling tone and a slap of noise."""
    t = times(seconds)
    body = np.tanh(2.2 * sweep(t, start, end, 0.5)) * decay(t, half, 0.001)
    slap = noise(rng, 0.09, 900, 5200)
    return mix((0, 1, body), (0, click, slap * decay(times(0.09), 0.014, 0.001)))


# --- Every game -------------------------------------------------------------

def tap(rng):
    t = times(0.07)
    return sweep(t, 900, 620) * decay(t, 0.011, 0.001)


def correct(rng):
    return mix((0, 0.8, mallet("E5")), (0.085, 1, mallet("B5", 0.7, 0.12)),
               (0.085, 0.3, bell("E6", 0.7, 0.12)))


def wrong(rng):
    # Low and soft: a miss, not a scolding.
    return mix((0, 1, mallet("D#5", 0.4, 0.07)), (0.13, 1, mallet("A4", 0.55, 0.11)),
               (0.13, 0.35, mallet("A#4", 0.55, 0.09)))


def tick(rng):
    t = times(0.06)
    return (np.sin(2 * np.pi * 1850 * t) * decay(t, 0.007, 0.0005)
            + 0.5 * np.sin(2 * np.pi * 1100 * t) * decay(t, 0.012, 0.0005))


def time_up(rng):
    ring = [(0.075 * i, 0.9 if i % 2 else 1, bell("G5" if i % 2 else "B5", 0.3, 0.05))
            for i in range(6)]
    return mix(*ring, (0.47, 0.9, mallet("C4", 0.6, 0.13)))


def victory(rng):
    run = [("G4", 0.0), ("C5", 0.13), ("E5", 0.26), ("G5", 0.39)]
    parts = [(at, 0.55, brass(n, 0.22, 0.3)) for n, at in run]
    parts += [(at, 0.4, mallet(n)) for n, at in run]
    parts += [(0.6, 0.5, brass(n, 1.3, 0.55)) for n in ("C5", "E5", "G5")]
    parts += [(0.6, 0.45, brass("C4", 1.3, 0.55))]
    parts += [(0.62 + 0.07 * i, 0.22, bell(n, 0.9, 0.14))
              for i, n in enumerate(["C6", "E6", "G6", "C7", "G6", "C7"])]
    return mix(*parts)


def defeat(rng):
    line = [("E5", 0.0, 0.3), ("D5", 0.27, 0.3), ("C5", 0.54, 0.3), ("A4", 0.81, 0.95)]
    parts = [(at, 0.6, brass(n, s, 0.35)) for n, at, s in line]
    parts += [(at, 0.35, mallet(n)) for n, at, _ in line]
    return mix(*parts, (0.81, 0.3, brass("E4", 0.95, 0.4)))


# --- Boss Fight -------------------------------------------------------------

def hit(rng):
    return thump(rng, 900, 170, 0.24, 0.05, 0.8)


def power_hit(rng):
    boom = thump(rng, 1000, 95, 0.6, 0.12, 0.9)
    crackle = noise(rng, 0.45, 500, 3500) * decay(times(0.45), 0.07, 0.001)
    return mix((0, 1, boom), (0, 0.4, crackle),
               (0.03, 0.25, bell("C6", 0.5, 0.09)), (0.03, 0.2, bell("G6", 0.5, 0.09)))


def hurt(rng):
    t = times(0.3)
    wobble = np.sin(2 * np.pi * np.cumsum(
        620 * 0.5 ** (t / 0.22) * (1 + 0.08 * np.sin(2 * np.pi * 24 * t))) / RATE)
    return mix((0, 0.8, thump(rng, 650, 150, 0.26, 0.05, 0.6)),
               (0.03, 0.6, np.tanh(2 * wobble) * decay(t, 0.07)))


def guard(rng):
    # Struck metal: partials that do not line up.
    t = times(0.7)
    ring = sum(a * np.sin(2 * np.pi * f * t) * decay(t, h, 0.001)
               for f, a, h in [(620, 1, 0.1), (1187, 0.8, 0.12), (1893, 0.6, 0.08),
                               (2741, 0.45, 0.06), (3907, 0.25, 0.04)])
    return mix((0, 0.5, ring), (0, 0.5, thump(rng, 360, 140, 0.15, 0.03, 0.6)))


def armor_break(rng):
    parts = [(0, 0.9, thump(rng, 900, 200, 0.2, 0.04, 0.9))]
    crack = noise(rng, 0.25, 1500, 7000) * decay(times(0.25), 0.03, 0.001)
    parts.append((0, 0.6, crack))
    # Shards falling, each later one quieter.
    for i in range(9):
        t = times(0.16)
        f = rng.uniform(1700, 4600)
        shard = np.sin(2 * np.pi * f * t) * decay(t, 0.022, 0.001)
        parts.append((0.05 + 0.045 * i + rng.uniform(0, 0.02), 0.3 * 0.86 ** i, shard))
    return mix(*parts)


def card_pop(rng):
    flick = noise(rng, 0.16, 1200, 6000) * swell(times(0.16), 0.16)
    t = times(0.12)
    pop = sweep(t, 380, 980, 0.6) * decay(t, 0.03, 0.002)
    return mix((0, 0.45, flick), (0.11, 1, pop), (0.14, 0.25, bell("G6", 0.35, 0.06)))


def spell_cast(rng):
    air = noise(rng, 0.45, 700, 5000) * swell(times(0.45), 0.45)
    climb = ["C5", "E5", "G5", "C6", "E6"]
    parts = [(0, 0.3, air)]
    parts += [(0.055 * i, 0.5, bell(n, 0.7, 0.1)) for i, n in enumerate(climb)]
    return echo(mix(*parts), 0.11, 0.22)


def heal(rng):
    parts = [(0.1 * i, 0.7, bell(n, 0.9, 0.17)) for i, n in enumerate(["G5", "A5", "C6"])]
    t = times(0.8)
    pad = (np.sin(2 * np.pi * hz("C5") * t) + np.sin(2 * np.pi * hz("E5") * t)) * swell(t, 0.8)
    return mix(*parts, (0, 0.25, pad))


def enemy_spell(rng):
    # The boss's magic: a dark glide down with a tremble.
    t = times(0.65)
    glide = sweep(t, 700, 210, 0.8) + 0.8 * sweep(t, 742, 223, 0.8)
    tremble = 1 - 0.45 * (0.5 + 0.5 * np.sin(2 * np.pi * 17 * t))
    air = noise(rng, 0.65, 400, 2200) * swell(t, 0.65)
    return mix((0, 0.6, np.tanh(1.5 * glide) * tremble * swell(t, 0.65)), (0, 0.4, air))


def enemy_down(rng):
    t = times(0.5)
    fall = sweep(t, 880, 130, 0.9) * decay(t, 0.25) * np.minimum((0.5 - t) / 0.05, 1)
    return mix((0, 0.5, fall), (0.46, 0.8, thump(rng, 600, 130, 0.3, 0.06, 0.6)),
               *[(0.62 + 0.08 * i, 0.5, bell(n, 0.6, 0.11))
                 for i, n in enumerate(["C6", "E6", "G6"])])


# --- Streaks ----------------------------------------------------------------

def _streak(first, second, sparkles):
    """`correct`, higher and brighter for each step of the combo."""
    parts = [(0, 0.8, mallet(first)), (0.085, 1, mallet(second, 0.7, 0.12)),
             (0.085, 0.3, bell(second, 0.7, 0.12))]
    parts += [(0.17 + 0.05 * i, 0.3, bell(n, 0.5, 0.08)) for i, n in enumerate(sparkles)]
    return mix(*parts)


def streak_2(rng):
    return _streak("G5", "C6", ["E6"])


def streak_3(rng):
    return _streak("A5", "D6", ["F#6", "A6"])


def streak_4(rng):
    return _streak("B5", "E6", ["G6", "B6"])


def streak_5(rng):
    return _streak("C6", "G6", ["C7", "E7", "G7"])


def streak_lost(rng):
    # The combo falls down the stairs.
    line = ["C6", "G#5", "F5", "C#5"]
    return mix(*[(0.075 * i, 0.9 - 0.1 * i, mallet(n, 0.4, 0.06)) for i, n in enumerate(line)],
               (0.32, 0.8, thump(rng, 620, 180, 0.2, 0.04, 0.4)))


def power_up(rng):
    t = times(0.3)
    zip_ = np.tanh(1.6 * sweep(t, 420, 1500, 1.4)) * swell(t, 0.3)
    return mix((0, 0.4, zip_), (0.2, 0.8, bell("E6", 0.6, 0.1)), (0.26, 0.7, bell("B6", 0.6, 0.1)))


# --- Summit Climb -----------------------------------------------------------

def _boot(rng):
    """A boot on gravel."""
    t = times(0.1)
    return (noise(rng, 0.1, 700, 3600) * decay(t, 0.018, 0.002)
            + 0.6 * sweep(t, 620, 260) * decay(t, 0.02, 0.001))


def climb(rng):
    steps = [(0.13 * i, 0.8, _boot(rng)) for i in range(3)]
    notes = [(0.13 * i, 0.45, mallet(n, 0.4, 0.07)) for i, n in enumerate(["C5", "E5", "G5"])]
    return mix(*steps, *notes)


def slip(rng):
    t = times(0.45)
    whistle = sweep(t, 1500, 420, 0.8) * swell(t, 0.62) * np.minimum((0.45 - t) / 0.03, 1)
    scrabble = [(0.05 * i, 0.4, _boot(rng)) for i in range(4)]
    # The rope catches at 0.45 s, when the climber stops falling.
    return mix((0, 0.5, whistle), *scrabble, (0.45, 1, thump(rng, 560, 200, 0.2, 0.04, 0.5)))


def pull_up(rng):
    # Two heaves on the rope, then up.
    t = times(0.16)
    heave = np.tanh(2 * sweep(t, 260, 520)) * swell(t, 0.16)
    creak = noise(rng, 0.16, 600, 2400) * swell(t, 0.16)
    one = mix((0, 0.5, heave), (0, 0.4, creak))
    return mix((0, 0.8, one), (0.2, 1, one), (0.4, 0.8, mallet("G5")), (0.48, 0.9, mallet("C6")),
               (0.48, 0.25, bell("C6", 0.6, 0.1)))


def rope_fray(rng):
    # A creak under strain, then a strand snaps.
    t = times(0.3)
    creak = np.sign(np.sin(2 * np.pi * np.cumsum(48 + 70 * t / t[-1]) / RATE))
    creak = creak * noise(rng, 0.3, 500, 2200) * swell(t, 0.4)
    snap = noise(rng, 0.12, 1400, 7000) * decay(times(0.12), 0.012, 0.0005)
    return mix((0, 0.6, creak), (0.3, 1, snap), (0.3, 0.7, thump(rng, 900, 240, 0.18, 0.03, 0.5)))


def storm(rng):
    t = times(1.5)
    gust = noise(rng, 1.5, 350, 1500) * swell(t, 1.5) * (0.75 + 0.25 * np.sin(2 * np.pi * 3.1 * t))
    crack = noise(rng, 0.8, 300, 4000) * decay(times(0.8), 0.13, 0.002)
    return mix((0, 0.5, gust), (0.35, 1, crack), (0.35, 0.6, thump(rng, 420, 90, 0.7, 0.16, 0.2)))


# --- Semester Rush ----------------------------------------------------------

def dice(rng):
    parts, at = [], 0.0
    for i in range(7):
        t = times(0.05)
        f = rng.uniform(900, 1700)
        click = np.sin(2 * np.pi * f * t) * decay(t, 0.006, 0.0005)
        parts.append((at, 1 - 0.09 * i, click + 0.6 * noise(rng, 0.05, 1500, 6000) * decay(t, 0.005, 0.0005)))
        at += 0.045 + 0.014 * i
    return mix(*parts)


def hop(rng):
    t = times(0.09)
    return sweep(t, 520, 880, 0.6) * decay(t, 0.02, 0.002) + 0.3 * _tock(t)


def _tock(t):
    return np.sin(2 * np.pi * 1320 * t) * decay(t, 0.006, 0.0005)


def shortcut(rng):
    t = times(0.8)
    slide = sweep(t, 380, 1500, 0.9) * swell(t, 0.8)
    air = noise(rng, 0.8, 900, 5000) * swell(t, 0.8)
    # It lands at 0.8 s, when the jump does.
    return mix((0, 0.45, slide), (0, 0.4, air), (0.8, 0.9, mallet("C6")), (0.8, 0.3, bell("G6", 0.6, 0.1)))


def your_turn(rng):
    return mix((0, 0.8, bell("G5", 0.6, 0.1)), (0.13, 1, bell("D6", 0.8, 0.14)))


def coin(rng):
    return mix((0, 0.8, bell("B5", 0.2, 0.04)), (0.07, 1, bell("E6", 0.7, 0.13)))


def trap(rng):
    # A spring, then the snap of the jaws.
    t = times(0.32)
    spring = np.sin(2 * np.pi * np.cumsum(
        480 * (1 + 0.35 * np.sin(2 * np.pi * 21 * t) * (1 - t / 0.32))) / RATE)
    snap = noise(rng, 0.1, 1200, 6500) * decay(times(0.1), 0.012, 0.0005)
    return mix((0, 1, snap), (0, 0.8, thump(rng, 760, 210, 0.18, 0.035, 0.4)),
               (0.05, 0.5, np.tanh(1.5 * spring) * decay(t, 0.09)))


def school_bell(rng):
    # The clapper strikes 14 times a second.
    ring = [(0.07 * i, 0.8, bell("E6", 0.35, 0.05)) for i in range(12)]
    return mix(*ring, *[(at, 0.35, bell("A6", 0.3, 0.04)) for at, _, _ in ring[::2]])


# How loud each one is on a phone: its loudest 50 ms above PHONE_LOW, in dBFS.
# Frequent ones sit back.
SOUNDS = {
    tap: -22, tick: -21, card_pop: -18, correct: -15, wrong: -16,
    time_up: -15, victory: -14, defeat: -15, hit: -13, power_hit: -11.5,
    hurt: -13, guard: -14, armor_break: -14, spell_cast: -16, heal: -16,
    enemy_spell: -16, enemy_down: -15,
    streak_2: -15, streak_3: -14.5, streak_4: -14.5, streak_5: -14,
    streak_lost: -15, power_up: -16,
    climb: -17, slip: -15, pull_up: -15, rope_fray: -14, storm: -14,
    dice: -18, hop: -21, shortcut: -17, your_turn: -17, coin: -18,
    trap: -14, school_bell: -17,
}
PEAK = 10 ** (-1.5 / 20)
PHONE_LOW = 400


def loudest(sound):
    window = int(RATE * 0.05)
    f = np.fft.rfftfreq(len(sound), 1 / RATE)
    phone = np.fft.rfft(sound) / (1 + (PHONE_LOW / np.maximum(f, 1)) ** 4)
    power = np.convolve(np.fft.irfft(phone, len(sound)) ** 2, np.ones(window) / window)
    return np.sqrt(power.max())


def finish(sound, level):
    """Trims the silent tail, sets the loudness and fades the end out."""
    heard = np.nonzero(np.abs(sound) > np.abs(sound).max() * 0.002)[0]
    sound = sound[:heard[-1] + 1] - np.mean(sound)
    sound = sound * 10 ** (level / 20) / loudest(sound)
    # Round off peaks instead of cutting them.
    over = np.abs(sound) > PEAK * 0.7
    knee = PEAK * 0.7
    sound[over] = np.sign(sound[over]) * (
        knee + (PEAK - knee) * np.tanh((np.abs(sound[over]) - knee) / (PEAK - knee)))
    fade = min(int(RATE * 0.012), len(sound) // 4)
    sound[-fade:] *= np.linspace(1, 0, fade)
    sound[:32] *= np.linspace(0, 1, 32)
    return sound


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    wanted = set(sys.argv[1:])
    unknown = wanted - {make.__name__ for make in SOUNDS}
    if unknown:
        sys.exit(f"No such sound: {', '.join(sorted(unknown))}")
    total = 0
    for make, level in SOUNDS.items():
        name = make.__name__
        if wanted and name not in wanted:
            continue
        sound = finish(make(np.random.default_rng(zlib.crc32(name.encode()))), level)
        data = np.round(sound * 32767).astype("<i2")
        with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
            f.setnchannels(1)
            f.setsampwidth(2)
            f.setframerate(RATE)
            f.writeframes(data.tobytes())
        total += 2 * len(data)
        spectrum = np.abs(np.fft.rfft(sound)) ** 2
        high = spectrum[np.fft.rfftfreq(len(sound), 1 / RATE) > PHONE_LOW].sum() / spectrum.sum()
        print(f"{name:12} {len(sound) / RATE:5.2f} s  "
              f"peak {20 * np.log10(np.abs(sound).max()):6.1f} dBFS  "
              f"loudest {20 * np.log10(loudest(sound)):6.1f} dBFS  "
              f"over {PHONE_LOW} Hz {high:4.0%}")
    print(f"{total / 1024:.0f} KB")


if __name__ == "__main__":
    main()
