#!/usr/bin/env python3
"""Generates every sound and the music track for Drawn to Water, from code.

No recorded or downloaded audio: each sound is built from sine waves and
filtered noise, so we own all of it. Re-run after changing anything here:

    python3 tools/make_audio.py        (needs numpy, scipy and ffmpeg)

There are three sound styles the player can pick in Settings (Glass, Wood and
Bubble). Each gets its own folder, game/audio/<style>/, holding the same set of
effects (.wav) and loops (.ogg). Music is per world, the same for everyone:
game/audio/music/<world>.ogg.

Phone-first: phone speakers play almost nothing below about 300 Hz, so low
sounds (the gate clunk, bass notes) carry upper harmonics that a phone can
play, and every effect is high-passed so no energy is wasted on rumble.
"""
import os
import subprocess
import wave

import numpy as np
from scipy.signal import butter, lfilter

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "game", "audio")
rng = np.random.default_rng(7)


def t_axis(sec):
    return np.arange(int(SR * sec)) / SR


def env(n, attack=0.005, decay=0.3):
    t = np.arange(n) / SR
    a = np.clip(t / max(attack, 1e-4), 0, 1)
    return a * np.exp(-t / decay)


def lp(x, hz, order=2):
    b, a = butter(order, hz / (SR / 2), "low")
    return lfilter(b, a, x)


def hp(x, hz, order=2):
    b, a = butter(order, hz / (SR / 2), "high")
    return lfilter(b, a, x)


def bp(x, lo, hi, order=2):
    b, a = butter(order, [lo / (SR / 2), hi / (SR / 2)], "band")
    return lfilter(b, a, x)


def norm(x, peak=0.8):
    m = np.max(np.abs(x)) or 1.0
    return x / m * peak


def fade_edges(x, ms=4):
    n = int(SR * ms / 1000)
    x = x.copy()
    x[:n] *= np.linspace(0, 1, n)
    x[-n:] *= np.linspace(1, 0, n)
    return x


def save_wav(d, name, x):
    x = np.clip(x, -1, 1)
    with wave.open(os.path.join(d, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())


def save_ogg(d, name, x, q=4):
    tmp = os.path.join(d, "_tmp.wav")
    x = np.clip(x, -1, 1)
    with wave.open(tmp, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis",
                    "-q:a", str(q), os.path.join(d, name + ".ogg")], check=True)
    os.remove(tmp)


def bell(freq, sec=1.2, decay=0.45, partials=((1, 1), (2.0, 0.35), (2.76, 0.25), (5.4, 0.08))):
    t = t_axis(sec)
    x = np.zeros_like(t)
    for mult, amp in partials:
        x += amp * np.sin(2 * np.pi * freq * mult * t) * np.exp(-t / (decay / mult ** 0.5))
    return x * np.clip(t / 0.003, 0, 1)


def keys(freq, sec=1.6, decay=0.7):
    """Soft electric-piano-ish note."""
    t = t_axis(sec)
    x = np.sin(2 * np.pi * freq * t + 0.6 * np.sin(2 * np.pi * freq * t) * np.exp(-t / 0.15))
    x += 0.15 * np.sin(2 * np.pi * freq * 2 * t) * np.exp(-t / 0.3)
    return x * env(len(t), 0.004, decay)


def note_hz(semis_from_a4):
    return 440.0 * 2 ** (semis_from_a4 / 12)


def mix_into(buf, x, at, gain=1.0, wrap=False):
    i = int(at * SR)
    n = len(x)
    if wrap:
        idx = (np.arange(n) + i) % len(buf)
        np.add.at(buf, idx, x * gain)
    else:
        end = min(len(buf), i + n)
        buf[i:end] += x[: end - i] * gain


def loop_noise(sec, colour_hz, xfade=0.25):
    """Seamless looping filtered noise."""
    n = int(SR * sec)
    m = int(SR * xfade)
    x = lp(rng.standard_normal(n + m), colour_hz)
    out = x[:n].copy()
    ramp = np.linspace(0, 1, m)
    out[:m] = x[n:n + m] * (1 - ramp) + x[:m] * ramp
    return out


def marimba(freq, sec=1.0, decay=0.35):
    """Warm wooden bar: strong fundamental, a short 4x overtone and a mallet knock."""
    t = t_axis(sec)
    x = np.sin(2 * np.pi * freq * t) * np.exp(-t / decay)
    x += 0.35 * np.sin(2 * np.pi * freq * 3.93 * t) * np.exp(-t / (decay * 0.18))
    x += 0.07 * np.sin(2 * np.pi * freq * 9.2 * t) * np.exp(-t / 0.012)
    x += 0.05 * bp(rng.standard_normal(len(t)), 800, 3000) * np.exp(-t / 0.004)
    return x * np.clip(t / 0.002, 0, 1)


def pluck(freq, sec=0.9, decay=0.22):
    """Round, toy-like pluck (soft triangle) for the Bubble style."""
    t = t_axis(sec)
    x = np.zeros_like(t)
    for k, a in ((1, 1.0), (3, 0.11), (5, 0.04)):
        x += a * np.sin(2 * np.pi * freq * k * t)
    x += 0.25 * np.sin(2 * np.pi * freq * 2 * t) * np.exp(-t / 0.05)
    return lp(x * env(len(t), 0.003, decay), 4000)


def bloop(freq, sec=0.25, decay=0.06, rise=0.35):
    """A bubble: a sine that slides up into its note."""
    t = t_axis(sec)
    f = freq * (1 - rise * np.exp(-t / 0.025))
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * env(len(t), 0.002, decay)
    return x + 0.15 * np.sin(2 * np.pi * np.cumsum(2 * f) / SR) * env(len(t), 0.002, decay * 0.5)


def woodblock(freq, sec=0.15):
    t = t_axis(sec)
    x = np.sin(2 * np.pi * freq * t) * np.exp(-t / 0.025)
    x += 0.5 * np.sin(2 * np.pi * freq * 1.48 * t) * np.exp(-t / 0.012)
    x += 0.25 * bp(rng.standard_normal(len(t)), 1200, 4000) * np.exp(-t / 0.003)
    return x


def add(*parts):
    """Sum sounds of different lengths (shorter ones are padded with silence)."""
    n = max(len(x) for x in parts)
    out = np.zeros(n)
    for x in parts:
        out[:len(x)] += x
    return out


def phone(x, hz=180):
    """Drop rumble a phone speaker can't play anyway."""
    return hp(x, hz)


# Melodic voice for each style: voice(freq, sec, decay)
VOICE = {
    "glass": lambda f, s, d: keys(f, s, d),
    "wood": lambda f, s, d: marimba(f, s, d * 0.6),
    "bubble": lambda f, s, d: pluck(f, s, d * 0.45),
}
# Sparkle on top of big moments
SPARK = {
    "glass": lambda f, s, d: bell(f, s, d),
    "wood": lambda f, s, d: marimba(f, s, d * 0.4) * 0.8,
    "bubble": lambda f, s, d: bloop(f, min(s, 0.4), 0.09),
}


def make_sfx(style, d):
    V = VOICE[style]
    S = SPARK[style]

    def wav(name, x, peak):
        save_wav(d, name, fade_edges(norm(phone(x), peak)))

    # Countdown ticks. The last one is higher.
    for name, f in (("tick", 880), ("tick_last", 1320)):
        if style == "glass":
            t = t_axis(0.18)
            x = np.sin(2 * np.pi * f * t) * np.exp(-t / 0.035)
            x += 0.3 * np.sin(2 * np.pi * f * 1.5 * t) * np.exp(-t / 0.02)
            x += 0.15 * bp(rng.standard_normal(len(t)), 1500, 5000) * np.exp(-t / 0.006)
        elif style == "wood":
            x = woodblock(f * 0.8)
        else:
            x = bloop(f * 0.8, 0.18, 0.04, 0.5)
        wav(name, x, 0.6)

    # Gate clunk: a thump, with harmonics so it is heard on a phone speaker.
    t = t_axis(0.45)
    f = 120 * np.exp(-t / 0.08) + 70
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = np.tanh(2.5 * (np.sin(ph) + 0.5 * np.sin(2 * ph) + 0.3 * np.sin(3 * ph))) * np.exp(-t / 0.12)
    x += 0.35 * lp(rng.standard_normal(len(t)), 1200) * np.exp(-t / 0.03)
    if style == "glass":
        x = add(x, 0.15 * bell(420, 0.45, 0.12))
    elif style == "wood":
        x = add(x, 0.4 * marimba(220, 0.45, 0.15))
    else:
        x = add(x, 0.5 * bloop(330, 0.45, 0.12, 0.6))
    wav("clunk", x, 0.85)

    # Splash: a burst of bubbly noise.
    t = t_axis(0.9)
    x = bp(rng.standard_normal(len(t)), 300, 3500) * env(len(t), 0.01, 0.22)
    nb = {"glass": 10, "wood": 6, "bubble": 18}[style]
    for _ in range(nb):
        at = rng.uniform(0.02, 0.5)
        bf = rng.uniform(500, 1400)
        mix_into(x, bloop(bf, 0.08, 0.025, -1.0) if style != "bubble" else bloop(bf, 0.1, 0.03), at, 0.25)
    x = lp(x, {"glass": 5000, "wood": 3200, "bubble": 5000}[style])
    wav("splash", x, 0.7)

    # Pour loop: rushing water. Played louder as more water flows.
    x = loop_noise(3.0, {"glass": 1800, "wood": 1200, "bubble": 1600}[style])
    x = hp(x, 250)
    wob = 1 + 0.25 * np.sin(2 * np.pi * np.arange(len(x)) / len(x) * 6)
    x = x * wob
    if style == "bubble":
        x = norm(x, 1.0)
        for _ in range(14):
            mix_into(x, bloop(rng.uniform(400, 1000), 0.1, 0.03), rng.uniform(0, 3.0), 0.5, wrap=True)
    save_ogg(d, "pour_loop", norm(x, 0.6))

    # Pencil scratch loop, played while the finger moves (same in every style).
    n = int(SR * 1.0)
    x = hp(loop_noise(1.0, 7000), 1800)
    grain = 0.6 + 0.4 * np.abs(np.sin(2 * np.pi * np.arange(n) / n * 23))
    save_ogg(d, "pencil_loop", norm(x * grain, 0.35))

    # Ring chime (the game plays it a note higher for each ring).
    if style == "glass":
        x = bell(note_hz(15), 1.4, 0.5)
    elif style == "wood":
        x = add(marimba(note_hz(15), 1.2, 0.45), 0.3 * marimba(note_hz(27), 0.8, 0.2))
    else:
        x = add(bloop(note_hz(15), 0.9, 0.25, 0.3), 0.3 * bloop(note_hz(27), 0.5, 0.1))
    wav("chime", x, 0.6)

    # Star pop (pitched up per star).
    fq = note_hz(12)
    if style == "glass":
        t = t_axis(0.5)
        x = np.sin(2 * np.pi * fq * t) * np.exp(-t / 0.12) + 0.4 * np.sin(2 * np.pi * fq * 4 * t) * np.exp(-t / 0.03)
    elif style == "wood":
        x = marimba(fq, 0.6, 0.2)
    else:
        x = bloop(fq, 0.4, 0.1, 0.45)
    wav("star", x, 0.6)

    # Button tap.
    if style == "glass":
        t = t_axis(0.09)
        f = 600 * np.exp(-t / 0.03) + 300
        x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.02)
    elif style == "wood":
        x = woodblock(700, 0.09)
    else:
        x = bloop(620, 0.1, 0.02, 0.5)
    wav("tap", x, 0.45)

    # Drop landing in the goal: tiny plip.
    if style == "glass":
        t = t_axis(0.12)
        f = 900 * (1 + 1.2 * t / 0.12)
        x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.03)
    elif style == "wood":
        x = marimba(1100, 0.15, 0.04)
    else:
        x = bloop(1000, 0.12, 0.03, 0.6)
    wav("plip", x, 0.4)

    # Fanfare for a 100% pour: a quick rising run with a sparkle on top.
    buf = np.zeros(int(SR * 2.2))
    for i, s in enumerate((3, 7, 10, 15, 19)):
        mix_into(buf, V(note_hz(s), 1.6, 0.6), i * 0.09, 0.7)
        mix_into(buf, S(note_hz(s + 12), 1.2, 0.35), i * 0.09 + 0.02, 0.25)
    mix_into(buf, S(note_hz(27), 1.6, 0.8), 0.5, 0.35)
    wav("fanfare", buf, 0.75)

    # So close: two gentle notes, the second lifts (encouraging).
    buf = np.zeros(int(SR * 1.4))
    mix_into(buf, V(note_hz(10), 1.2, 0.5), 0.0, 0.7)
    mix_into(buf, V(note_hz(14), 1.2, 0.6), 0.16, 0.7)
    wav("so_close", buf, 0.6)

    # Not passed: soft falling notes, no harsh buzzer.
    buf = np.zeros(int(SR * 1.5))
    for i, s in enumerate((7, 3, 0)):
        mix_into(buf, V(note_hz(s), 1.0, 0.45), i * 0.14, 0.6)
    wav("fail", lp(buf, 3000), 0.5)

    # Level clear (passed, under 100%): a short bright lift.
    buf = np.zeros(int(SR * 1.3))
    for i, s in enumerate((3, 10, 15)):
        mix_into(buf, V(note_hz(s), 1.0, 0.5), i * 0.08, 0.7)
    wav("clear", buf, 0.65)

    # Style preview for the Settings button: a little four-note phrase.
    buf = np.zeros(int(SR * 1.6))
    for i, s in enumerate((3, 7, 10, 14)):
        mix_into(buf, V(note_hz(s), 1.2, 0.5), i * 0.13, 0.6)
    wav("preview", buf, 0.6)


# Music is per WORLD, the same for every player; sound styles change only the
# effects. Longer loops (about 1.5 to 2 minutes, in two
# sections) so the music doesn't wear thin: the most common complaint about
# puzzle-game music is a short loop that repeats.
MUSIC = {
    "spring": dict(bpm=72, voice=lambda f: keys(f, 1.8, 0.9), vel=(0.22, 0.13), pad=0.05, drips=True, rest=0.3),
    "coast": dict(bpm=66, voice=lambda f: marimba(f, 1.4, 0.5), vel=(0.26, 0.16), pad=0.035, drips=False, rest=0.35),
    "dunes": dict(bpm=60, voice=lambda f: keys(f, 2.2, 1.1), vel=(0.2, 0.12), pad=0.06, drips=False, rest=0.45),
    "woods": dict(bpm=76, voice=lambda f: marimba(f, 1.9, 0.8), vel=(0.22, 0.14), pad=0.05, drips=True, rest=0.3),
    "storm": dict(bpm=64, voice=lambda f: pluck(f, 1.2, 0.35), vel=(0.22, 0.14), pad=0.07, drips=True, rest=0.4),
    "peaks": dict(bpm=84, voice=lambda f: pluck(f, 0.9, 0.25), vel=(0.24, 0.15), pad=0.03, drips=True, rest=0.4, bubbly=True),
}

def make_music(world, d):
    """A calm, watery loop in two sections for one world."""
    m = MUSIC[world]
    beat = 60 / m["bpm"]
    bars = 32
    total = bars * 4 * beat
    buf = np.zeros(int(SR * total))
    # D major. Section A: Dmaj9, Bm7, Gmaj7, A6sus. Section B: Gmaj7, A, F#m7, Bm7.
    # Semitones from A4; the first number is the bass note.
    sec_a = [[-19, -12, -7, -3, 4], [-22, -10, -7, -3, 0], [-26, -14, -10, -7, -2], [-24, -12, -5, -3, 2]]
    sec_b = [[-26, -14, -10, -7, -2], [-24, -12, -8, -5, 2], [-15, -15, -12, -8, -3], [-22, -10, -7, -3, 0]]
    pent = [-7, -5, -3, 0, 2, 5, 7, 9, 12, 14]  # D major pentatonic around A4
    r = np.random.default_rng(11)
    for bar in range(bars):
        part_b = bar >= 16
        ch = (sec_b if part_b else sec_a)[(bar // 2) % 4]
        t0 = bar * 4 * beat
        if bar % 2 == 0:
            # Pad: very soft sines with a slow swell, held for 2 bars.
            n = int(SR * (8 * beat + 1.5))
            tt = np.arange(n) / SR
            pad = np.zeros(n)
            for s in ch[1:]:
                f = note_hz(s)
                pad += np.sin(2 * np.pi * f * tt) + 0.2 * np.sin(2 * np.pi * f * 2.003 * tt)
            sw = np.clip(tt / 1.8, 0, 1) * np.clip((8 * beat + 1.5 - tt) / 1.5, 0, 1)
            mix_into(buf, lp(pad * sw, 1200), t0, m["pad"], wrap=True)
            # Bass, with an octave on top so phones can hear the line.
            for b in (0, 4):
                bt = np.arange(int(SR * 3 * beat)) / SR
                f = note_hz(ch[0])
                bass = (np.sin(2 * np.pi * f * bt) + 0.45 * np.sin(4 * np.pi * f * bt)) * env(len(bt), 0.02, 1.2)
                mix_into(buf, bass, t0 + b * beat, 0.2, wrap=True)
        # Section B breathes: every 4th bar has only the first note.
        sparse = part_b and bar % 4 == 3
        for k in range(8):
            if sparse and k > 0:
                break
            if r.random() < m["rest"] + (0.15 if part_b else 0) and k not in (0, 4):
                continue
            s = ch[1 + (k % 4)] + 12 if k % 2 == 0 else r.choice(pent)
            vel = m["vel"][0] if k in (0, 4) else m["vel"][1]
            mix_into(buf, m["voice"](note_hz(s)), t0 + k * beat / 2, vel, wrap=True)
        if m["drips"]:
            for _ in range(r.integers(1, 3)):
                at = t0 + r.uniform(0, 4 * beat)
                if m.get("bubbly"):
                    drip = bloop(r.uniform(900, 1500), 0.15, 0.04)
                else:
                    dt = t_axis(0.15)
                    f0 = r.uniform(1800, 2600)
                    f = f0 * (1 + 0.9 * dt / 0.15)
                    drip = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-dt / 0.035)
                mix_into(buf, drip, at, 0.05, wrap=True)
    # A touch of echo for space (wraps so the loop stays seamless).
    dl = int(SR * beat * 0.75)
    echo = np.roll(lp(buf, 2500), dl) * 0.28 + np.roll(lp(buf, 1800), 2 * dl) * 0.12
    buf = hp(buf + echo, 60)
    save_ogg(d, world, norm(buf, 0.55), q=1)


STYLES = ["glass", "wood", "bubble"]


def main():
    global rng
    import sys
    os.makedirs(OUT, exist_ok=True)
    if len(sys.argv) > 2 and sys.argv[1] == "music":
        # Only remake some worlds' music: python3 tools/make_audio.py music coast peaks
        md = os.path.join(OUT, "music")
        for world in sys.argv[2:]:
            rng = np.random.default_rng(7)
            make_music(world, md)
            print("made music", world)
        return
    for style in STYLES:
        rng = np.random.default_rng(7)
        d = os.path.join(OUT, style)
        os.makedirs(d, exist_ok=True)
        make_sfx(style, d)
        print("made", style)
    md = os.path.join(OUT, "music")
    os.makedirs(md, exist_ok=True)
    for world in MUSIC:
        rng = np.random.default_rng(7)
        make_music(world, md)
        print("made music", world)


if __name__ == "__main__":
    main()
