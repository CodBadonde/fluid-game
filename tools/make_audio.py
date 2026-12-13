#!/usr/bin/env python3
"""Generates every sound and the music track for Drawn to Water, from code.

No recorded or downloaded audio: each sound is built from sine waves and
filtered noise, so we own all of it. Re-run after changing anything here:

    python3 tools/make_audio.py        (needs numpy, scipy and ffmpeg)

Writes short effects as .wav and the loops/music as .ogg into game/audio/.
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


def save_wav(name, x):
    x = np.clip(x, -1, 1)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())


def save_ogg(name, x, q=4):
    tmp = os.path.join(OUT, "_tmp.wav")
    x = np.clip(x, -1, 1)
    with wave.open(tmp, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis",
                    "-q:a", str(q), os.path.join(OUT, name + ".ogg")], check=True)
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


def main():
    os.makedirs(OUT, exist_ok=True)

    # Countdown ticks: a soft wooden "tok". The last one is higher.
    for name, f in (("tick", 880), ("tick_last", 1320)):
        t = t_axis(0.18)
        x = np.sin(2 * np.pi * f * t) * np.exp(-t / 0.035)
        x += 0.3 * np.sin(2 * np.pi * f * 1.5 * t) * np.exp(-t / 0.02)
        x += 0.15 * bp(rng.standard_normal(len(t)), 1500, 5000) * np.exp(-t / 0.006)
        save_wav(name, fade_edges(norm(x, 0.6)))

    # Gate clunk: a low thump with a little metal.
    t = t_axis(0.45)
    f = 120 * np.exp(-t / 0.08) + 55
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.12)
    x += 0.35 * lp(rng.standard_normal(len(t)), 900) * np.exp(-t / 0.03)
    x += 0.12 * bell(420, 0.45, 0.12)
    save_wav("clunk", fade_edges(norm(x, 0.85)))

    # Splash: a burst of bubbly noise.
    t = t_axis(0.9)
    x = bp(rng.standard_normal(len(t)), 300, 3500) * env(len(t), 0.01, 0.22)
    for _ in range(10):
        at = rng.uniform(0.02, 0.5)
        bf = rng.uniform(500, 1400)
        bt = t_axis(0.08)
        bub = np.sin(2 * np.pi * np.cumsum(bf * (1 + 1.5 * bt / 0.08)) / SR) * np.exp(-bt / 0.025)
        mix_into(x, bub, at, 0.25)
    save_wav("splash", fade_edges(norm(lp(x, 5000), 0.7)))

    # Pour loop: rushing water. Played louder as more water flows.
    x = loop_noise(3.0, 1800)
    x = hp(x, 150)
    wob = 1 + 0.25 * np.sin(2 * np.pi * np.arange(len(x)) / len(x) * 6)
    save_ogg("pour_loop", norm(x * wob, 0.6))

    # Pencil scratch loop, played while the finger moves.
    n = int(SR * 1.0)
    x = hp(loop_noise(1.0, 7000), 1800)
    grain = 0.6 + 0.4 * np.abs(np.sin(2 * np.pi * np.arange(n) / n * 23))
    save_ogg("pencil_loop", norm(x * grain, 0.35))

    # Marker chime (played at rising pitches in the game).
    x = bell(note_hz(15), 1.4, 0.5)  # C6
    save_wav("chime", fade_edges(norm(x, 0.6)))

    # Star pop: a bright marimba-ish note (pitched up per star).
    t = t_axis(0.5)
    fq = note_hz(12)  # A5
    x = np.sin(2 * np.pi * fq * t) * np.exp(-t / 0.12) + 0.4 * np.sin(2 * np.pi * fq * 4 * t) * np.exp(-t / 0.03)
    save_wav("star", fade_edges(norm(x, 0.6)))

    # Button tap.
    t = t_axis(0.09)
    f = 600 * np.exp(-t / 0.03) + 300
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.02)
    save_wav("tap", fade_edges(norm(x, 0.45)))

    # Drop landing in the goal: tiny plip.
    t = t_axis(0.12)
    f = 900 * (1 + 1.2 * t / 0.12)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.03)
    save_wav("plip", fade_edges(norm(x, 0.4)))

    # Fanfare for a 100% pour: a quick rising arpeggio with a bell shimmer.
    buf = np.zeros(int(SR * 2.2))
    for i, s in enumerate((3, 7, 10, 15, 19)):
        mix_into(buf, keys(note_hz(s), 1.6, 0.6), i * 0.09, 0.7)
        mix_into(buf, bell(note_hz(s + 12), 1.2, 0.35), i * 0.09 + 0.02, 0.25)
    mix_into(buf, bell(note_hz(27), 1.6, 0.8), 0.5, 0.35)
    save_wav("fanfare", fade_edges(norm(buf, 0.75)))

    # So close: two gentle notes, the second lifts (encouraging).
    buf = np.zeros(int(SR * 1.4))
    mix_into(buf, keys(note_hz(10), 1.2, 0.5), 0.0, 0.7)
    mix_into(buf, keys(note_hz(14), 1.2, 0.6), 0.16, 0.7)
    save_wav("so_close", fade_edges(norm(buf, 0.6)))

    # Not passed: soft descending notes, no harsh buzzer.
    buf = np.zeros(int(SR * 1.5))
    for i, s in enumerate((7, 3, 0)):
        mix_into(buf, keys(note_hz(s), 1.0, 0.45), i * 0.14, 0.6)
    save_wav("fail", fade_edges(norm(lp(buf, 3000), 0.5)))

    # Level clear (passed, under 100%): a short bright lift.
    buf = np.zeros(int(SR * 1.3))
    for i, s in enumerate((3, 10, 15)):
        mix_into(buf, keys(note_hz(s), 1.0, 0.5), i * 0.08, 0.7)
    save_wav("clear", fade_edges(norm(buf, 0.65)))

    make_music()


def make_music():
    """A calm, watery loop: soft keys over a slow pad, with the odd drip."""
    bpm = 72
    beat = 60 / bpm
    bars = 16
    total = bars * 4 * beat
    buf = np.zeros(int(SR * total))
    # D major: Dmaj9, Bm7, Gmaj7, A6sus (2 bars each). Semitones from A4.
    chords = [
        [-19, -12, -7, -3, 4],   # D2? root, D3, A3, C#4? (rich voicing)
        [-22, -10, -7, -3, 0],   # B
        [-26, -14, -10, -7, -2], # G
        [-24, -12, -5, -3, 2],   # A
    ]
    pent = [-7, -5, -3, 0, 2, 5, 7, 9, 12, 14]  # D major pentatonic around A4
    r = np.random.default_rng(11)
    for bar in range(bars):
        ch = chords[(bar // 2) % 4]
        t0 = bar * 4 * beat
        # Pad: very soft sines with slow swell, sustained across 2 bars.
        if bar % 2 == 0:
            n = int(SR * (8 * beat + 1.5))
            tt = np.arange(n) / SR
            pad = np.zeros(n)
            for s in ch[1:]:
                f = note_hz(s)
                pad += np.sin(2 * np.pi * f * tt) + 0.2 * np.sin(2 * np.pi * f * 2.003 * tt)
            sw = np.clip(tt / 1.8, 0, 1) * np.clip((8 * beat + 1.5 - tt) / 1.5, 0, 1)
            mix_into(buf, lp(pad * sw, 1200), t0, 0.05, wrap=True)
            # Bass
            for b in (0, 4):
                bt = np.arange(int(SR * 3 * beat)) / SR
                bass = np.sin(2 * np.pi * note_hz(ch[0]) * bt) * env(len(bt), 0.02, 1.2)
                mix_into(buf, bass, t0 + b * beat, 0.22, wrap=True)
        # Keys: a gentle arpeggio on 8th notes, with rests.
        for k in range(8):
            if r.random() < 0.3 and k not in (0, 4):
                continue
            s = ch[1 + (k % 4)] + 12 if k % 2 == 0 else r.choice(pent)
            vel = 0.22 if k in (0, 4) else 0.13
            mix_into(buf, keys(note_hz(s), 1.8, 0.9), t0 + k * beat / 2, vel, wrap=True)
        # Drips: occasional high, falling plinks.
        for _ in range(r.integers(1, 3)):
            at = t0 + r.uniform(0, 4 * beat)
            dt = t_axis(0.15)
            f0 = r.uniform(1800, 2600)
            f = f0 * (1 + 0.9 * dt / 0.15)
            drip = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-dt / 0.035)
            mix_into(buf, drip, at, 0.05, wrap=True)
    # A touch of echo for space (wraps so the loop stays seamless).
    d = int(SR * beat * 0.75)
    echo = np.roll(lp(buf, 2500), d) * 0.28 + np.roll(lp(buf, 1800), 2 * d) * 0.12
    buf = buf + echo
    save_ogg("music", norm(buf, 0.55), q=3)


if __name__ == "__main__":
    main()
