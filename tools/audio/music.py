#!/usr/bin/env python3
"""Offline music renderer for Requiem: The Ten Kings.

Every track written here is original music, composed for this project and
synthesized from nothing by this script (additive, subtractive and
Karplus-Strong synthesis, numpy only). No samples or recordings are used.
The project releases the rendered tracks under CC0.

Run from the repository root:

    python3 tools/audio/music.py            # render every track
    python3 tools/audio/music.py town boss  # render only these ids

Output: assets/audio/music/<id>.ogg, Ogg Vorbis, 44.1 kHz stereo,
`ffmpeg -c:a libvorbis -q:a 3`. Rendering is deterministic (fixed seeds).

Design follows docs/design/style-guide.md, "Music": restraint, solo
instruments, drones and long reverb; the Prelude is the fullest and warmest,
and each step of the descent thins the ensemble.

Musical material (all [G], invented for the game):
- "Requiem" (main theme): D F E | A C B | D, in D Dorian.
- "Motif of the Way": a hymn-like G major phrase, B A G | B D D | E D C B | A.
- "Motif of the Kings": chords stacked in pure 3:2 fifths, tuned exactly,
  with no vibrato or detune, so they sound cold and too perfect.

Loops are seamless: every note is written into a circular buffer exactly one
loop long, so a note or reverb tail that runs past the end wraps onto the
start, and filters and reverb are applied as circular convolutions.
"""

import os
import subprocess
import sys
import time

import numpy as np

SR = 44100
TAU = 2.0 * np.pi
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_DIR = os.path.join(ROOT, "assets", "audio", "music")
CEILING = 10 ** (-1.5 / 20)  # peak ceiling before encoding (-1.5 dBFS)


# ---------------------------------------------------------------------------
# Pitch and notation helpers
# ---------------------------------------------------------------------------

_PC = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def nm(name):
    """'D4' / 'F#3' / 'Bb2' -> MIDI number."""
    i, acc = 1, 0
    while name[i] in "#b":
        acc += 1 if name[i] == "#" else -1
        i += 1
    return 12 * (int(name[i:]) + 1) + _PC[name[0]] + acc


def mtof(m):
    return 440.0 * 2.0 ** ((m - 69) / 12.0)


def parse(spec):
    """'D4:2 F4:1 r:1 A3+D4:2' -> [(beat, [midi...], beats)]."""
    out, beat = [], 0.0
    for tok in spec.split():
        name, d = tok.split(":")
        d = float(d)
        if name != "r":
            out.append((beat, [nm(x) for x in name.split("+")], d))
        beat += d
    return out


CHORDS = {
    "C": (0, (0, 4, 7)), "D": (2, (0, 4, 7)), "Dm": (2, (0, 3, 7)),
    "Eb": (3, (0, 4, 7)), "Em": (4, (0, 3, 7)), "F": (5, (0, 4, 7)),
    "G": (7, (0, 4, 7)), "Gm": (7, (0, 3, 7)), "A": (9, (0, 4, 7)),
    "Am": (9, (0, 3, 7)), "Bb": (10, (0, 4, 7)), "Bm": (11, (0, 3, 7)),
}


def chord_tones(name, lo, hi):
    root, ivs = CHORDS[name]
    pcs = {(root + i) % 12 for i in ivs}
    return [m for m in range(lo, hi + 1) if m % 12 in pcs]


def chord_root(name, lo):
    """Lowest root of the chord at or above MIDI note lo."""
    root = CHORDS[name][0]
    m = lo
    while m % 12 != root:
        m += 1
    return m


def chord_fifth(name, lo):
    root, ivs = CHORDS[name]
    m = lo
    while m % 12 != (root + 7) % 12:
        m += 1
    return m


# ---------------------------------------------------------------------------
# Filters (implemented here: RBJ biquads and one-pole filters, applied
# through their exact frequency response on an FFT grid)
# ---------------------------------------------------------------------------

def biquad(kind, f0, q=0.707, gain_db=0.0):
    """Return (b, a) for an RBJ-cookbook biquad."""
    f0 = min(f0, SR * 0.45)
    A = 10 ** (gain_db / 40.0)
    w0 = TAU * f0 / SR
    cw, sw = np.cos(w0), np.sin(w0)
    alpha = sw / (2.0 * q)
    if kind == "lp":
        b = [(1 - cw) / 2, 1 - cw, (1 - cw) / 2]
        a = [1 + alpha, -2 * cw, 1 - alpha]
    elif kind == "hp":
        b = [(1 + cw) / 2, -(1 + cw), (1 + cw) / 2]
        a = [1 + alpha, -2 * cw, 1 - alpha]
    elif kind == "bp":
        b = [alpha, 0.0, -alpha]
        a = [1 + alpha, -2 * cw, 1 - alpha]
    elif kind == "peak":
        b = [1 + alpha * A, -2 * cw, 1 - alpha * A]
        a = [1 + alpha / A, -2 * cw, 1 - alpha / A]
    elif kind in ("lowshelf", "highshelf"):
        sa = 2 * np.sqrt(A) * alpha
        if kind == "lowshelf":
            b = [A * ((A + 1) - (A - 1) * cw + sa), 2 * A * ((A - 1) - (A + 1) * cw),
                 A * ((A + 1) - (A - 1) * cw - sa)]
            a = [(A + 1) + (A - 1) * cw + sa, -2 * ((A - 1) + (A + 1) * cw),
                 (A + 1) + (A - 1) * cw - sa]
        else:
            b = [A * ((A + 1) + (A - 1) * cw + sa), -2 * A * ((A - 1) + (A + 1) * cw),
                 A * ((A + 1) + (A - 1) * cw - sa)]
            a = [(A + 1) - (A - 1) * cw + sa, 2 * ((A - 1) - (A + 1) * cw),
                 (A + 1) - (A - 1) * cw - sa]
    else:
        raise ValueError(kind)
    b, a = np.array(b), np.array(a)
    return b / a[0], a / a[0]


def onepole(kind, fc):
    p = np.exp(-TAU * fc / SR)
    if kind == "lp":
        return np.array([1 - p, 0.0, 0.0]), np.array([1.0, -p, 0.0])
    return np.array([(1 + p) / 2, -(1 + p) / 2, 0.0]), np.array([1.0, -p, 0.0])


def response(filters, n):
    """Complex response of a chain of (b, a) filters on an rfft grid of size n."""
    w = TAU * np.fft.rfftfreq(n)
    z1 = np.exp(-1j * w)
    z2 = z1 * z1
    H = np.ones_like(z1)
    for b, a in filters:
        H *= (b[0] + b[1] * z1 + b[2] * z2) / (a[0] + a[1] * z1 + a[2] * z2)
    return H


def filt(x, *filters, circular=False, pad=0.25):
    """Apply filters to x (last axis). circular=True treats x as one loop."""
    if not filters:
        return x
    n = x.shape[-1]
    size = n if circular else n + int(pad * SR)
    X = np.fft.rfft(x, size)
    y = np.fft.irfft(X * response(filters, size), size)
    return y[..., :n]


def shape_noise(n, rng, mag_fn):
    """Noise of length n with spectrum magnitude mag_fn(freq_hz); periodic in n."""
    f = np.fft.rfftfreq(n, 1.0 / SR)
    spec = (rng.standard_normal(len(f)) + 1j * rng.standard_normal(len(f))) * mag_fn(f)
    spec[0] = 0
    x = np.fft.irfft(spec, n)
    s = x.std()
    return x / s if s > 0 else x


# ---------------------------------------------------------------------------
# Envelopes and oscillators
# ---------------------------------------------------------------------------

def adsr(dur, a, d, s, r, curve=1.0):
    dur = max(dur, 0.01)
    a, d, r = max(a, 0.002), max(d, 0.002), max(r, 0.005)
    n = int((dur + r) * SR) + 1
    t = np.arange(n) / SR
    if dur <= a:
        xs, ys = [0, dur], [0, dur / a]
    elif dur <= a + d:
        xs, ys = [0, a, dur], [0, 1, 1 - (1 - s) * (dur - a) / d]
    else:
        xs, ys = [0, a, a + d, dur], [0, 1, s, s]
    xs.append(dur + r)
    ys.append(0.0)
    e = np.interp(t, xs, ys)
    return e ** curve if curve != 1.0 else e


def slow_noise(n, rng, points_per_s=3.0):
    k = max(4, int(n / SR * points_per_s) + 2)
    return np.interp(np.arange(n), np.linspace(0, n, k), rng.standard_normal(k))


def phase(f, n, rng, vib_rate=5.0, vib_depth=0.0, vib_delay=0.2, drift=0.0, glide=None):
    """Running phase (radians) of a voice with delayed vibrato and slow drift."""
    t = np.arange(n) / SR
    fi = np.full(n, float(f))
    if vib_depth:
        ramp = np.clip((t - vib_delay) / 0.5, 0.0, 1.0)
        fi *= 1.0 + vib_depth * ramp * np.sin(TAU * vib_rate * t + rng.uniform(0, TAU))
    if drift:
        fi *= 1.0 + drift * slow_noise(n, rng)
    if glide is not None:
        fi *= glide
    return TAU * np.cumsum(fi) / SR


def norm(x, vel):
    p = np.max(np.abs(x))
    return x * (vel / p) if p > 0 else x


# ---------------------------------------------------------------------------
# Instruments. Each returns a mono numpy array; dur is the gate in seconds.
# ---------------------------------------------------------------------------

def bowed(f, dur, vel, rng, a=0.15, d=0.25, s=0.85, r=0.4, vib=0.0045,
          bright=1.0, nmax=40, noise=0.025):
    """Bowed string (cello, viola, violin, low string section)."""
    env = adsr(dur, a, d, s, r, curve=1.3)
    n = len(env)
    ph = phase(f, n, rng, 5.2 + rng.uniform(-0.3, 0.3), vib, min(0.3, dur * 0.4), 0.0012)
    H = max(1, min(nmax, int(15000 / f)))
    span = 1.5 + 9.0 * bright * vel * env  # harmonics that speak, follows the bow
    out = np.zeros(n)
    for k in range(1, H + 1):
        fk = k * f
        body = (1 + 0.9 * np.exp(-((fk - 300) / 180) ** 2)
                + 0.4 * np.exp(-((fk - 1000) / 300) ** 2)
                + 0.7 * np.exp(-((fk - 2300) / 800) ** 2))
        out += (body / k) * np.exp(-(k - 1) / span) * np.sin(k * ph + rng.uniform(0, TAU))
    if noise:
        hiss = filt(rng.standard_normal(n), biquad("bp", 2500, 0.8))
        out += noise * hiss * out.std()
    return norm(out * env, vel)


def flute(f, dur, vel, rng, harm=(1, 0.32, 0.12, 0.06, 0.025), breath=0.10,
          vib=0.005, a=0.07, r=0.2):
    """Wooden flute: near-sine tone, breath noise and a soft chiff."""
    env = adsr(dur, a, 0.12, 0.9, r, curve=1.2)
    n = len(env)
    t = np.arange(n) / SR
    ph = phase(f, n, rng, 4.8 + rng.uniform(-0.3, 0.3), vib, 0.35, 0.001)
    tone = sum(h * np.sin((k + 1) * ph) for k, h in enumerate(harm) if (k + 1) * f < 15000)
    air = filt(rng.standard_normal(n), biquad("bp", min(f * 2.0, 9000), 0.9), biquad("hp", 900))
    air *= breath * (0.6 * env + 2.5 * np.exp(-t / 0.035))
    return norm(tone * env + air, vel)


def ocarina(f, dur, vel, rng):
    return flute(f, dur, vel, rng, harm=(1, 0.05, 0.03, 0.01), breath=0.06, vib=0.003,
                 a=0.09, r=0.3)


def brass(f, dur, vel, rng, a=0.15, d=0.3, s=0.8, r=0.45, voices=2, bright=1.0,
          det=5.0, vib=0.0):
    """Brass: sawtooth spectrum whose brightness follows the breath (swells)."""
    env = adsr(dur, a, d, s, r, curve=1.2)
    n = len(env)
    t = np.arange(n) / SR
    scoop = 1.0 - 0.012 * np.exp(-t / 0.06)
    H = max(1, min(30, int(12000 / f)))
    span = 0.6 + 8.0 * bright * vel * env ** 1.3
    out = np.zeros(n)
    for v in range(voices):
        cents = 0.0 if voices == 1 else (v / (voices - 1) - 0.5) * 2 * det
        ph = phase(f * 2 ** (cents / 1200), n, rng, 5.0, vib, 0.4, 0.001, glide=scoop)
        for k in range(1, H + 1):
            out += (1.0 / k) * np.exp(-(k - 1) / span) * np.sin(k * ph + rng.uniform(0, TAU))
    return norm(out * env, vel)


def horn(f, dur, vel, rng):
    return brass(f, dur, vel, rng, a=0.06, d=0.2, s=0.85, r=0.3, voices=2, bright=0.5,
                 det=3.0, vib=0.003)


FORMANTS = {  # vowel: (centre Hz, gain, width Hz)
    "a": ((800, 1.0, 110), (1150, 0.5, 120), (2900, 0.12, 160), (3900, 0.05, 180)),
    "o": ((480, 1.0, 90), (820, 0.45, 100), (2830, 0.08, 140)),
    "u": ((330, 1.0, 70), (720, 0.18, 90), (2530, 0.04, 170)),
    "e": ((420, 1.0, 80), (1700, 0.35, 110), (2700, 0.22, 150)),
}


def formant_gain(fk, vowel):
    g = 0.02
    for c, amp, w in FORMANTS[vowel]:
        g += amp * np.exp(-0.5 * ((fk - c) / w) ** 2)
    return g


def choir(f, dur, vel, rng, vowel="a", voices=4, det=9.0, vib=0.006, a=0.4, r=0.9,
          perfect=False):
    """Vowel pad from detuned voices through formants. perfect: no detune/vibrato."""
    env = adsr(dur, a, 0.3, 0.9, r, curve=1.5)
    n = len(env)
    out = np.zeros(n)
    for v in range(voices):
        cents = 0.0 if perfect else rng.uniform(-det, det)
        fv = f * 2 ** (cents / 1200)
        ph = phase(fv, n, rng, 4.8 + rng.uniform(-0.4, 0.4), 0.0 if perfect else vib, 0.25,
                   0.0 if perfect else 0.0015)
        H = max(1, int(6000 / fv))
        for k in range(1, H + 1):
            g = formant_gain(k * fv, vowel) / k ** 0.35
            if g > 0.01:
                out += g * np.sin(k * ph + rng.uniform(0, TAU))
    return norm(out * env, vel)


def pad(f, dur, vel, rng, a=1.5, r=2.0, voices=3, det=7.0, cutoff=1400.0):
    """Warm string-section pad: detuned saws, steep spectral roll-off."""
    env = adsr(dur, a, 0.5, 0.9, r, curve=1.4)
    n = len(env)
    H = max(1, min(30, int(9000 / f)))
    out = np.zeros(n)
    for v in range(voices):
        cents = (v / max(1, voices - 1) - 0.5) * 2 * det
        ph = phase(f * 2 ** (cents / 1200), n, rng, 5.0, 0.002, 0.5, 0.0015)
        for k in range(1, H + 1):
            out += (1.0 / k) * np.exp(-k * f / cutoff) * np.sin(k * ph + rng.uniform(0, TAU))
    return norm(out * env, vel)


def drone(f, dur, vel, rng, a=3.0, r=4.0, harm=(1, 0.6, 0.35, 0.2, 0.12, 0.07)):
    """Slowly beating low drone (two voices a fraction of a hertz apart)."""
    env = adsr(dur, a, 1.0, 1.0, r, curve=1.5)
    n = len(env)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for beat in (-0.09, 0.11):
        ph = phase(f + beat, n, rng, 0.0, 0.0, 0.0, 0.0006)
        bright = 0.6 + 0.4 * np.sin(TAU * 0.07 * t + rng.uniform(0, TAU))
        for k, h in enumerate(harm, 1):
            out += h * bright ** (k - 1) * np.sin(k * ph + rng.uniform(0, TAU))
    return norm(out * env, vel)


def glass(f, dur, vel, rng, a=1.2, r=2.5):
    """Glassy shimmer: pure partials with a fast tremolo on the upper ones."""
    env = adsr(dur, a, 0.5, 0.9, r, curve=1.5)
    n = len(env)
    t = np.arange(n) / SR
    trem = 1.0 + 0.35 * np.sin(TAU * 6.3 * t + rng.uniform(0, TAU))
    out = np.sin(TAU * f * t)
    for ratio, amp in ((2.0, 0.3), (3.0, 0.14), (4.16, 0.09), (5.43, 0.05)):
        if f * ratio < 16000:
            out += amp * trem * np.sin(TAU * f * ratio * t + rng.uniform(0, TAU))
    return norm(out * env, vel)


def ks(f, length, t60, bright, pos, rng, loss=0.25):
    """Karplus-Strong plucked string. The loop filter is the symmetric 3-tap
    (loss, 1 - 2 loss, loss): higher loss, darker string. Each block of N - 1
    samples depends only on earlier blocks, so a block is one numpy step; the
    result is resampled so the pitch is exact."""
    P = SR / f
    N = max(3, int(round(P)))
    ratio = N / P
    n_out = int(length * SR)
    n_gen = int(n_out * ratio) + 4
    exc = rng.uniform(-1, 1, N)
    exc = exc - 0.9 * np.roll(exc, max(1, int(pos * N)))  # pluck position
    # Softer finger, fewer highs: low-pass the (periodic) excitation in place.
    fc = 700.0 + 6000.0 * bright ** 2
    E = np.fft.rfft(exc)
    E *= np.exp(-0.5 * (np.fft.rfftfreq(N, 1.0 / SR) / fc) ** 2)
    exc = np.fft.irfft(E, N)
    exc -= exc.mean()
    rho = 10 ** (-3.0 / (t60 * f))
    c0, c1 = rho * (1 - 2 * loss), rho * loss
    y = np.zeros(n_gen + 1)  # y[0] is a leading zero so y[j - N - 1] is defined
    y[1:N + 1] = exc[: min(N, n_gen)]
    j, step = N + 1, N - 1
    while j < n_gen + 1:
        e = min(j + step, n_gen + 1)
        y[j:e] = c0 * y[j - N:e - N] + c1 * (y[j - N + 1:e - N + 1] + y[j - N - 1:e - N - 1])
        j = e
    g = y[1:]
    return np.interp(np.arange(n_out) * ratio, np.arange(len(g)), g)


def _pluck(f, dur, vel, rng, t60, bright, pos, body=(), sine=0.0, damp=0.12, loss=0.25):
    ring = dur + damp
    x = ks(f, ring, t60, bright, pos, rng, loss)
    n = len(x)
    t = np.arange(n) / SR
    if sine:
        x = x / (np.max(np.abs(x)) + 1e-9) + sine * np.sin(TAU * f * t) * np.exp(-t / (t60 / 4))
    if body:
        x = filt(x, *body, pad=0.05)
    gate = np.clip((dur + damp - t) / damp, 0.0, 1.0)  # finger damps the string
    return norm(x * gate, vel)


def guitar(f, dur, vel, rng):
    """Nylon-string guitar, finger-picked."""
    return _pluck(f, dur, vel, rng, t60=4.0 * (196 / f) ** 0.4, bright=0.45, pos=0.17,
                  body=(biquad("peak", 110, 1.2, 4), biquad("peak", 220, 1.5, 3),
                        biquad("lp", 3500, 0.7)), damp=0.15, loss=0.1)


def harp(f, dur, vel, rng):
    return _pluck(f, dur, vel, rng, t60=5.0 * (262 / f) ** 0.3, bright=0.6, pos=0.3,
                  sine=0.35, body=(biquad("lp", 6500, 0.7),), damp=0.4, loss=0.08)


def lyre(f, dur, vel, rng):
    return _pluck(f, dur, vel, rng, t60=4.0 * (262 / f) ** 0.3, bright=0.55, pos=0.22,
                  sine=0.2, body=(biquad("peak", 400, 1.0, 3), biquad("lp", 5500, 0.7)),
                  damp=0.3, loss=0.1)


def oud(f, dur, vel, rng):
    return _pluck(f, dur, vel, rng, t60=1.1, bright=0.8, pos=0.11,
                  body=(biquad("peak", 300, 1.0, 4), biquad("lp", 4000, 0.7)), damp=0.1, loss=0.06)


def bell(f, vel, rng, length=6.0):
    """Struck bell: inharmonic partials, the high ones dying first."""
    n = int(length * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for ratio, amp, decay in ((0.5, 0.6, 4.0), (1.0, 1.0, 3.0), (1.183, 0.6, 2.2),
                              (1.506, 0.4, 1.8), (2.0, 0.35, 1.4), (2.514, 0.25, 1.0),
                              (2.662, 0.2, 0.9), (3.011, 0.15, 0.7), (4.166, 0.1, 0.5)):
        if f * ratio < 16000:
            out += amp * np.exp(-t / decay) * np.sin(TAU * f * ratio * t + rng.uniform(0, TAU))
    out *= 1 - np.exp(-t / 0.002)
    return norm(out, vel)


def anvil(f0, vel, rng):
    """Anvil / iron strike: hard inharmonic ring, a click and a dull thud."""
    n = int(2.0 * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for ratio, amp, decay in ((1.0, 1.0, 0.9), (2.76, 0.6, 0.5), (5.40, 0.4, 0.3),
                              (8.93, 0.25, 0.2), (13.34, 0.15, 0.12)):
        if f0 * ratio < 18000:
            out += amp * np.exp(-t / decay) * np.sin(TAU * f0 * ratio * t + rng.uniform(0, TAU))
    click = filt(rng.standard_normal(n), biquad("hp", 2500)) * np.exp(-t / 0.006) * 0.8
    thud = np.sin(TAU * 110 * t) * np.exp(-t / 0.08) * 0.7
    return norm(out + click + thud, vel)


def kick(vel, rng):
    n = int(0.6 * SR)
    t = np.arange(n) / SR
    f = 46 + 90 * np.exp(-t / 0.035)
    body = np.sin(TAU * np.cumsum(f) / SR) * np.exp(-t / 0.22)
    click = filt(rng.standard_normal(n), biquad("lp", 3000)) * np.exp(-t / 0.004) * 0.4
    return norm(body + click, vel)


def taiko(vel, rng, f0=52.0):
    """Big war drum."""
    n = int(1.6 * SR)
    t = np.arange(n) / SR
    f = f0 + 55 * np.exp(-t / 0.05)
    body = np.sin(TAU * np.cumsum(f) / SR) * np.exp(-t / 0.55)
    skin = filt(rng.standard_normal(n), biquad("lp", 500)) * np.exp(-t / 0.12) * 0.8
    slap = filt(rng.standard_normal(n), biquad("bp", 1500, 0.7)) * np.exp(-t / 0.012) * 0.3
    return norm(body + skin + slap, vel)


def tom(f0, vel, rng):
    n = int(0.8 * SR)
    t = np.arange(n) / SR
    f = f0 * (1 + 0.5 * np.exp(-t / 0.03))
    body = np.sin(TAU * np.cumsum(f) / SR) * np.exp(-t / 0.3)
    skin = filt(rng.standard_normal(n), biquad("lp", 1500)) * np.exp(-t / 0.05) * 0.4
    return norm(body + skin, vel)


def snare(vel, rng):
    n = int(0.45 * SR)
    t = np.arange(n) / SR
    wires = filt(rng.standard_normal(n), biquad("bp", 3500, 0.6), biquad("hp", 1200))
    wires *= np.exp(-t / 0.13)
    tone = (np.sin(TAU * 185 * t) + 0.5 * np.sin(TAU * 330 * t)) * np.exp(-t / 0.07) * 0.6
    return norm(wires + tone, vel)


def timpani(f, vel, rng):
    n = int(3.0 * SR)
    t = np.arange(n) / SR
    glide = 1 + 0.02 * np.exp(-t / 0.08)
    out = np.zeros(n)
    for ratio, amp, decay in ((1.0, 1.0, 1.6), (1.5, 0.5, 1.0), (1.99, 0.35, 0.8),
                              (2.44, 0.2, 0.6), (2.98, 0.1, 0.45)):
        out += amp * np.exp(-t / decay) * np.sin(TAU * np.cumsum(f * ratio * glide) / SR)
    mallet = filt(rng.standard_normal(n), biquad("lp", 800)) * np.exp(-t / 0.02) * 0.6
    return norm(out + mallet, vel)


def hand_dum(vel, rng):
    """Frame drum, low open stroke."""
    n = int(0.6 * SR)
    t = np.arange(n) / SR
    f = 78 * (1 + 0.6 * np.exp(-t / 0.02))
    body = np.sin(TAU * np.cumsum(f) / SR) * np.exp(-t / 0.2)
    slap = filt(rng.standard_normal(n), biquad("lp", 2000)) * np.exp(-t / 0.01) * 0.25
    return norm(body + slap, vel)


def hand_tek(vel, rng):
    """Frame drum, rim stroke."""
    n = int(0.3 * SR)
    t = np.arange(n) / SR
    rim = filt(rng.standard_normal(n), biquad("bp", 2600, 1.4)) * np.exp(-t / 0.03)
    ring = np.sin(TAU * 430 * t) * np.exp(-t / 0.05) * 0.3
    return norm(rim + ring, vel)


# ---------------------------------------------------------------------------
# Mixer and reverb
# ---------------------------------------------------------------------------

def make_ir(rt, rng, predelay=0.025, damp=0.55):
    """Stereo reverb impulse: decaying noise whose highs die faster."""
    n = int(rt * 1.15 * SR)
    t = np.arange(n) / SR
    f = np.fft.rfftfreq(n, 1.0 / SR)
    low_m = 1 / (1 + (f / 600) ** 4)
    high_m = (f / 3000) ** 4 / (1 + (f / 3000) ** 4)
    mid_m = np.clip(1 - low_m - high_m, 0, 1)
    irs = []
    for _ in range(2):
        X = np.fft.rfft(rng.standard_normal(n))
        low, mid, high = (np.fft.irfft(X * m, n) for m in (low_m, mid_m, high_m))
        ir = (low * np.exp(-6.9 * t / rt) + mid * np.exp(-6.9 * t / (rt * 0.8))
              + high * np.exp(-6.9 * t / (rt * damp * 0.6)))
        ir *= np.clip(t / 0.03, 0, 1)  # diffuse onset
        ir = np.concatenate([np.zeros(int(predelay * SR)), ir])
        irs.append(ir / np.sqrt(np.sum(ir ** 2)))
    return irs


class Mix:
    """Buses of stereo audio. loop=True writes notes circularly into a buffer
    exactly one loop long, so the loop wraps seamlessly."""

    def __init__(self, seconds, loop=True, seed=0):
        self.L = int(round(seconds * SR))
        self.loop = loop
        self.buses = {}
        self.rng = np.random.default_rng(seed)

    def bus(self, name, gain=1.0, send=0.25, eq=()):
        self.buses[name] = {"buf": np.zeros((2, self.L)), "gain": gain, "send": send,
                            "eq": list(eq)}

    def add(self, name, t, x, pan=0.0, gain=1.0):
        th = (np.clip(pan, -1, 1) + 1) * np.pi / 4
        gl, gr = np.cos(th) * gain, np.sin(th) * gain
        buf = self.buses[name]["buf"]
        start = int(round(t * SR))
        if self.loop:
            pos, i = start % self.L, 0
            while i < len(x):
                m = min(len(x) - i, self.L - pos)
                buf[0, pos:pos + m] += gl * x[i:i + m]
                buf[1, pos:pos + m] += gr * x[i:i + m]
                i += m
                pos = 0
        else:
            if start >= self.L:
                return
            if start < 0:
                x, start = x[-start:], 0
            m = min(len(x), self.L - start)
            buf[0, start:start + m] += gl * x[:m]
            buf[1, start:start + m] += gr * x[:m]

    def render(self, rt=3.0, wet=0.35, damp=0.55, predelay=0.025):
        circ = self.loop
        dry = np.zeros((2, self.L))
        send = np.zeros(self.L)
        for b in self.buses.values():
            buf = filt(b["buf"], *b["eq"], circular=circ) if b["eq"] else b["buf"]
            dry += b["gain"] * buf
            send += b["send"] * b["gain"] * (buf[0] + buf[1]) * 0.5
        irs = make_ir(rt, np.random.default_rng(7), predelay, damp)
        size = self.L if circ else self.L + len(irs[0])
        S = np.fft.rfft(send, size)
        out = dry.copy()
        for ch in range(2):
            out[ch] += wet * np.fft.irfft(S * np.fft.rfft(irs[ch], size), size)[: self.L]
        return filt(out, biquad("hp", 28, 0.7), circular=circ)


def play(mix, bus, inst, events, beat_s, t0=0.0, vel=0.8, pan=0.0, legato=1.0,
         human=0.006, transpose=0, spread=0.0, **kw):
    """Schedule parsed events [(beat, [midi], beats)] on a bus."""
    rng = mix.rng
    for beat, notes, dur in events:
        for i, m in enumerate(notes):
            t = t0 + beat * beat_s + rng.normal(0, human)
            v = vel * float(np.clip(1 + rng.normal(0, 0.05), 0.7, 1.2))
            x = inst(mtof(m + transpose), dur * beat_s * legato, v, rng, **kw)
            p = pan + (spread * (i / max(1, len(notes) - 1) - 0.5) * 2 if len(notes) > 1 else 0)
            mix.add(bus, t, x, p)


def master(x, rms_db=-20.0, max_boost_peak=1.5):
    """Bring RMS near the target without driving the soft limiter too hard,
    then soft-limit peaks to CEILING."""
    rms = np.sqrt(np.mean(x ** 2))
    g = 10 ** (rms_db / 20) / max(rms, 1e-9)
    peak = np.max(np.abs(x))
    g = min(g, max_boost_peak * CEILING / max(peak, 1e-9))
    y = x * g
    thr = 0.6 * CEILING
    a = np.abs(y)
    over = a > thr
    y[over] = np.sign(y[over]) * (thr + (CEILING - thr) * np.tanh((a[over] - thr) / (CEILING - thr)))
    return y


def fingerpick(chords, beat_s, start_beat=0, vel=0.55, top_vel=0.5, lo_bass=40):
    """Travis-style 8th-note pattern per 4/4 bar: bass, alternate bass, three
    upper chord tones. Returns parsed-style events."""
    ev = []
    for i, ch in enumerate(chords):
        b0 = start_beat + 4 * i
        bass = chord_root(ch, lo_bass)
        alt = chord_fifth(ch, lo_bass)
        if alt > bass + 9:
            alt -= 12
        if alt < lo_bass:
            alt += 12
        up = chord_tones(ch, 55, 70)[:3]
        pat = [(0.0, bass, 1.8, vel), (0.5, up[1], 1.0, top_vel * 0.8), (1.0, up[2], 1.0, top_vel),
               (1.5, up[0], 0.9, top_vel * 0.7), (2.0, alt, 1.8, vel * 0.9),
               (2.5, up[1], 1.0, top_vel * 0.8), (3.0, up[2], 0.9, top_vel),
               (3.5, up[0], 0.6, top_vel * 0.7)]
        for b, m, d, v in pat:
            ev.append((b0 + b, m, d, v))
    return ev


def play_vel(mix, bus, inst, ev, beat_s, pan=0.0, human=0.008, spread=0.0):
    rng = mix.rng
    for b, m, d, v in ev:
        t = b * beat_s + rng.normal(0, human)
        x = inst(mtof(m), d * beat_s, v * float(np.clip(1 + rng.normal(0, 0.06), 0.7, 1.2)), rng)
        p = pan + spread * ((m - 60) / 24.0)
        mix.add(bus, t, x, p)


# ---------------------------------------------------------------------------
# The musical material
# ---------------------------------------------------------------------------

REQUIEM = "D4:2 F4:1 E4:1 A3:2 C4:1 B3:1 D4:4"         # main theme, D Dorian
REQUIEM_ANSWER = "F4:1 G4:1 A4:2 G4:1 F4:1 E4:2"
WAY = ("B4:2 A4:1 G4:1 B4:1 D5:1 D5:2 E5:1 D5:1 C5:1 B4:1 A4:4 "
       "B4:2 A4:1 G4:1 E4:1 G4:1 A4:2 B4:1 A4:1 G4:1 F#4:1 G4:4")  # Motif of the Way
WAY_CHORDS = ["G", "G", "C", "D", "G", "Em", "C|D", "G"]


def bars_of(chords, beats_per_bar=4):
    """['G', 'C|D'] -> [(beat, chord, beats)] (a bar may split in halves)."""
    out = []
    for i, c in enumerate(chords):
        parts = c.split("|")
        d = beats_per_bar / len(parts)
        for j, p in enumerate(parts):
            out.append((i * beats_per_bar + j * d, p, d))
    return out


def merge_chords(bars):
    merged = []
    for b, c, d in bars:
        if merged and merged[-1][1] == c:
            merged[-1] = (merged[-1][0], c, merged[-1][2] + d)
        else:
            merged.append((b, c, d))
    return merged


def pad_chords(mix, bus, chords, beat_s, lo, hi, vel=0.5, inst=pad, overlap=1.0, **kw):
    rng = mix.rng
    for b, c, d in merge_chords(bars_of(chords)):
        for m in chord_tones(c, lo, hi):
            x = inst(mtof(m), d * beat_s * overlap, vel, rng, **kw)
            mix.add(bus, b * beat_s, x, pan=rng.uniform(-0.5, 0.5))


# ---------------------------------------------------------------------------
# Tracks
# ---------------------------------------------------------------------------

def track_title():
    """Main theme "Requiem": cello and a lone voice over a drone and soft pad."""
    bars = 16
    L = 60.0
    B = L / (bars * 4)  # 64 BPM
    mx = Mix(L, seed=101)
    mx.bus("drone", gain=0.55, send=0.3)
    mx.bus("pad", gain=0.28, send=0.5, eq=[biquad("lp", 2500)])
    mx.bus("cello", gain=0.9, send=0.35, eq=[biquad("peak", 250, 1.0, 2)])
    mx.bus("voice", gain=0.55, send=0.5)
    mx.bus("harp", gain=0.35, send=0.5)
    for i in range(0, bars, 2):
        for m in (nm("D2"), nm("A2")):
            mx.add("drone", i * 4 * B, drone(mtof(m), 9 * B, 0.7, mx.rng), pan=-0.2 if m < 40 else 0.2)
    chords = ["Dm", "Dm", "Dm", "Am", "Dm", "F", "G", "Dm",
              "Dm", "Am", "Dm", "F", "G", "Am", "Dm", "Dm"]
    pad_chords(mx, "pad", chords, B, 50, 67, vel=0.4, overlap=1.15)
    play(mx, "cello", bowed, parse(REQUIEM), B, t0=8 * B, vel=0.8, legato=1.02)
    play(mx, "cello", bowed, parse(REQUIEM_ANSWER + " D4:4"), B, t0=20 * B, vel=0.75)
    play(mx, "voice", choir, parse("D5:2 F5:1 E5:1 A4:2 C5:1 B4:1 D5:4"), B, t0=32 * B,
         vel=0.7, vowel="u", voices=1, vib=0.007, a=0.25, r=0.8, pan=0.15)
    play(mx, "cello", bowed, parse("D3:4 A2:4 D3:4"), B, t0=32 * B, vel=0.55, pan=-0.2)
    play(mx, "cello", bowed, parse(REQUIEM_ANSWER + " C4:2 B3:1 A3:1 D4:4"), B, t0=44 * B,
         vel=0.8)
    for beat, note in ((0, "D3"), (2, "A3"), (16, "D3"), (18, "F3"), (19, "A3"),
                       (32, "D3"), (34, "A3"), (48, "G3"), (56, "A2"), (60, "D3")):
        mx.add("harp", beat * B, harp(mtof(nm(note)), 3.0, 0.5, mx.rng), pan=-0.35)
    return mx.render(rt=5.0, wet=0.45), -21.0


def track_prelude():
    """Prelude, Harrowmere: harp arpeggios, flute on the Way, strings, choir, drum."""
    bars = 28
    L = 75.0
    B = L / (bars * 4)  # 89.6 BPM
    mx = Mix(L, seed=202)
    mx.bus("harp", gain=0.45, send=0.3)
    mx.bus("pad", gain=0.35, send=0.35, eq=[biquad("lp", 3500)])
    mx.bus("bass", gain=0.45, send=0.2)
    mx.bus("flute", gain=0.7, send=0.3)
    mx.bus("violin", gain=0.55, send=0.35)
    mx.bus("choir", gain=0.4, send=0.45)
    mx.bus("drum", gain=0.42, send=0.15)
    chords = (["G", "C", "G", "D"] + WAY_CHORDS
              + ["Em", "C", "G", "D", "Em", "C", "Am|D", "G"] + WAY_CHORDS)
    rng = mx.rng
    # Harp arpeggios in 8ths.
    for b, c, d in bars_of(chords):
        tones = [chord_root(c, 43)] + chord_tones(c, 55, 74)[:5]
        idx = [0, 1, 2, 3, 4, 3, 2, 1]
        for k in range(int(d * 2)):
            m = tones[idx[k % 8] % len(tones)]
            x = harp(mtof(m), 1.2 * B, 0.45 if k % 4 else 0.6, rng)
            mx.add("harp", (b + k * 0.5) * B + rng.normal(0, 0.005), x, pan=(m - 62) / 30)
    pad_chords(mx, "pad", chords, B, 52, 69, vel=0.45, a=0.6, r=1.2, overlap=1.05)
    for b, c, d in merge_chords(bars_of(chords)):
        x = bowed(mtof(chord_root(c, 36)), d * B, 0.5, rng, a=0.2, vib=0.003)
        mx.add("bass", b * B, x, pan=-0.1)
    play(mx, "flute", flute, parse(WAY), B, t0=16 * B, vel=0.8, pan=0.1)
    counter = ("E5:2 D5:1 B4:1 C5:2 E5:2 D5:3 B4:1 A4:4 "
               "B4:2 G4:1 E4:1 G4:2 C5:2 C5:1 B4:1 A4:2 G4:4")
    play(mx, "violin", bowed, parse(counter), B, t0=48 * B, vel=0.7, pan=-0.2, vib=0.006,
         a=0.1)
    play(mx, "flute", flute, parse(WAY), B, t0=80 * B, vel=0.75, pan=0.1)
    # The village sings the Way an octave down, with a held harmony.
    play(mx, "choir", choir, parse(WAY), B, t0=80 * B, vel=0.6, transpose=-12, vowel="a",
         voices=4, a=0.12, r=0.5, pan=-0.1)
    for b, c, d in merge_chords(bars_of(WAY_CHORDS)):
        for m in chord_tones(c, 50, 62)[:2]:
            mx.add("choir", (80 + b) * B, choir(mtof(m), d * B, 0.35, rng, vowel="o", voices=3,
                                                 a=0.3, r=0.6), pan=0.3)
    # Hand drum from bar 5.
    for bar in range(4, bars):
        for beat, kind, v in ((0, "d", 0.8), (1.5, "t", 0.45), (2, "d", 0.6), (3, "t", 0.5),
                              (3.5, "t", 0.35)):
            x = hand_dum(v, rng) if kind == "d" else hand_tek(v, rng)
            mx.add("drum", (bar * 4 + beat) * B + rng.normal(0, 0.004), x, pan=0.25)
    return mx.render(rt=2.8, wet=0.3), -19.0


def track_town():
    """Act I towns: finger-picked nylon guitar, wooden flute, harp, hand drum."""
    bars = 24
    L = 75.0
    B = L / (bars * 4)  # 76.8 BPM
    mx = Mix(L, seed=303)
    mx.bus("guitar", gain=0.6, send=0.22)
    mx.bus("flute", gain=0.62, send=0.32)
    mx.bus("harp", gain=0.38, send=0.4)
    mx.bus("drum", gain=0.32, send=0.15)
    cycle = ["Dm", "G", "Dm", "C", "F", "C", "G", "Dm"]
    chords = cycle * 3
    play_vel(mx, "guitar", guitar, fingerpick(chords, B, vel=0.6, top_vel=0.45), B, pan=-0.1,
             spread=0.3)
    phrase = ("A4:2 B4:1 C5:1 D5:3 A4:1 C5:2 B4:1 G4:1 A4:4 "
              "F4:1 G4:1 A4:2 E4:2 G4:2 A4:1 G4:1 E4:1 D4:1 D4:4")
    play(mx, "flute", flute, parse(phrase), B, t0=32 * B, vel=0.75, pan=0.2, vib=0.004)
    play(mx, "flute", flute, parse("D5:2 F5:1 E5:1 A4:2 C5:1 B4:1 D5:4"), B, t0=64 * B,
         vel=0.65, pan=0.2)
    play(mx, "harp", harp, parse("F5:1 G5:1 A5:2 G5:1 E5:1 C5:2 D5:1 B4:1 G4:2 A4:4"), B,
         t0=80 * B, vel=0.6, pan=0.35)
    for beat, c in ((0, "Dm"), (32, "Dm"), (64, "Dm")):
        for k, m in enumerate(chord_tones(c, 57, 74)):
            mx.add("harp", (beat + k * 0.12) * B, harp(mtof(m), 3 * B, 0.4, mx.rng), pan=0.35)
    rng = mx.rng
    for bar in range(4, bars):
        for beat, kind, v in ((0, "d", 0.7), (1.5, "t", 0.35), (2.5, "d", 0.45),
                              (3, "t", 0.4)):
            x = hand_dum(v, rng) if kind == "d" else hand_tek(v, rng)
            mx.add("drum", (bar * 4 + beat) * B + rng.normal(0, 0.006), x, pan=0.3)
    return mx.render(rt=2.5, wet=0.3), -20.0


def track_dry():
    """Dry riverbed wastes: drone, ocarina, distant bells, oud, wind. Free time."""
    L = 75.0
    mx = Mix(L, seed=404)
    n = mx.L
    rng = mx.rng
    mx.bus("drone", gain=0.5, send=0.35)
    mx.bus("ocarina", gain=0.6, send=0.5)
    mx.bus("bell", gain=0.22, send=0.85, eq=[biquad("lp", 2500)])
    mx.bus("oud", gain=0.4, send=0.4)
    mx.bus("wind", gain=0.16, send=0.2)
    for i, t in enumerate(np.arange(0, L, 12.5)):
        mx.add("drone", t, drone(mtof(nm("D2")), 15.0, 0.7, rng, a=5.0, r=6.0), pan=-0.2)
        if i % 2 == 0:
            mx.add("drone", t + 3, drone(mtof(nm("A2")), 18.0, 0.45, rng, a=6.0, r=6.0), pan=0.25)
    for t0, spec in ((6.0, "D5:1.2 Eb5:0.6 D5:2.5"),
                     (20.0, "F5:0.8 Eb5:0.8 D5:0.8 C5:0.6 D5:3.0"),
                     (37.0, "A4:1.5 Bb4:0.7 A4:3.0"),
                     (52.0, "G5:0.7 F5:0.7 Eb5:1.2 D5:0.6 C5:0.6 D5:3.5"),
                     (67.0, "A4:1.0 D5:3.0")):
        play(mx, "ocarina", ocarina, parse(spec), 1.0, t0=t0, vel=0.7, pan=0.15, human=0.02)
    for t, note in ((2.0, "D4"), (15.5, "A3"), (29.0, "D4"), (44.5, "Eb4"), (46.2, "D4"),
                    (60.0, "A3"), (71.0, "D4")):
        mx.add("bell", t, bell(mtof(nm(note)), 0.6, rng, 7.0), pan=-0.5)
    play(mx, "oud", oud, parse("D3:0.35 Eb3:0.35 D3:1.2"), 1.0, t0=12.0, vel=0.6, pan=-0.3)
    play(mx, "oud", oud, parse("A2:0.3 Bb2:0.3 A2:0.6 G2:0.4 A2:1.5"), 1.0, t0=31.0, vel=0.6,
         pan=-0.3)
    play(mx, "oud", oud, parse("D3:0.3 F3:0.3 Eb3:0.3 D3:1.5"), 1.0, t0=57.5, vel=0.55, pan=-0.3)
    # Wind: two bands of periodic noise with periodic swells.
    t = np.arange(n) / n
    low = shape_noise(n, rng, lambda f: np.exp(-0.5 * (np.log2(np.maximum(f, 1) / 350) / 1.2) ** 2))
    whistle = shape_noise(n, rng, lambda f: np.exp(-0.5 * (np.log2(np.maximum(f, 1) / 1300) / 0.35) ** 2))
    sw1 = 0.5 + 0.5 * np.sin(TAU * 3 * t) * np.sin(TAU * 5 * t + 1.0)
    sw2 = np.clip(np.sin(TAU * 4 * t + 2.0) * np.sin(TAU * 7 * t), 0, 1) ** 2
    wind = low * (0.25 + 0.75 * sw1) + 0.35 * whistle * sw2
    mx.add("wind", 0, wind * 0.5, pan=-0.4)
    mx.add("wind", 0, np.roll(wind, n // 3) * 0.5, pan=0.4)
    return mx.render(rt=6.0, wet=0.5, damp=0.45, predelay=0.06), -23.0


def track_gates():
    """Gates of Hades: low brass swells, anvils, a single cello."""
    bars = 20
    L = 75.0
    B = L / (bars * 4)  # 64 BPM
    mx = Mix(L, seed=505)
    rng = mx.rng
    mx.bus("brass", gain=0.75, send=0.4, eq=[biquad("lp", 3000)])
    mx.bus("boom", gain=0.5, send=0.4)
    mx.bus("anvil", gain=0.3, send=0.6, eq=[biquad("peak", 3000, 1.0, -3)])
    mx.bus("cello", gain=0.75, send=0.4)
    mx.bus("air", gain=0.1, send=0.3)
    chords = ["Dm", "Bb", "Gm", "A", "Dm", "C", "Bb", "A", "Dm", "Dm"]
    for i, c in enumerate(chords):
        b = i * 8
        tones = [chord_root(c, 31)] + chord_tones(c, chord_root(c, 31) + 7, 55)[:3]
        for m in tones:
            x = brass(mtof(m), 7.4 * B, 0.75, rng, a=3.0, d=2.5, s=0.55, r=2.0, voices=3,
                      bright=0.8, det=6.0)
            mx.add("brass", b * B, x, pan=rng.uniform(-0.4, 0.4))
        mx.add("boom", b * B, taiko(0.9, rng, f0=42.0), pan=0.0)
    hits = []
    for i in range(len(chords)):
        hits += [(i * 8 + 0.0, 0.8), (i * 8 + 3.0, 0.45)]
        if i % 2 == 1:
            hits.append((i * 8 + 6.5, 0.55))
    for beat, v in hits:
        f0 = float(rng.choice([620.0, 740.0, 880.0, 990.0]))
        mx.add("anvil", beat * B + rng.normal(0, 0.01), anvil(f0, v, rng), pan=rng.uniform(-0.6, 0.6))
    cello_line = ("D3:4 F3:2 E3:2 A2:4 C3:2 Bb2:2 D3:8 F3:2 G3:2 A3:4 "
                  "G3:2 F3:2 E3:4 D3:8")
    play(mx, "cello", bowed, parse(cello_line), B, t0=32 * B, vel=0.8, pan=0.15, vib=0.005,
         a=0.3)
    play(mx, "cello", bowed, parse("A2:8"), B, t0=16 * B, vel=0.5, pan=0.15, a=1.0)
    t = np.arange(mx.L) / mx.L
    hum = shape_noise(mx.L, rng, lambda f: 1 / (1 + (f / 180) ** 4))
    mx.add("air", 0, hum * (0.6 + 0.4 * np.sin(TAU * 5 * t)) * 0.4, pan=0.0)
    return mx.render(rt=6.0, wet=0.42, damp=0.5, predelay=0.04), -20.0


def _battle_drums(mx, bars, B, rng, fills_every=4, heavy=1.0):
    for bar in range(bars):
        b0 = bar * 4
        for beat, v in ((0, 0.9), (0.75, 0.5), (2, 0.8), (2.5, 0.55)):
            mx.add("drums", (b0 + beat) * B, kick(v, rng), pan=0.0)
        for beat in (0, 2):
            mx.add("drums", (b0 + beat) * B, taiko(0.85 * heavy, rng), pan=-0.1)
        for beat in (1, 3):
            mx.add("drums", (b0 + beat) * B, tom(110, 0.7, rng), pan=0.2)
        if bar % fills_every == fills_every - 1:
            for k, f0 in enumerate((200, 180, 160, 140, 125, 110, 98, 88)):
                mx.add("drums", (b0 + 2 + k * 0.25) * B, tom(f0, 0.55 + k * 0.04, rng),
                       pan=0.5 - k * 0.12)


def track_battle():
    """Battle: low string ostinato, war drums, cello lead, choir stabs."""
    bars = 29
    L = 50.0
    B = L / (bars * 4)  # 139.2 BPM
    mx = Mix(L, seed=606)
    rng = mx.rng
    mx.bus("strings", gain=0.8, send=0.15, eq=[biquad("lp", 4500)])
    mx.bus("drums", gain=0.6, send=0.15)
    mx.bus("cello", gain=0.7, send=0.25)
    mx.bus("choir", gain=0.42, send=0.35)
    chords = (["Dm"] + ["Dm", "Dm", "Bb", "C", "Dm", "Gm", "A", "A"] * 2
              + ["Bb", "C", "Dm", "Dm", "Bb", "C", "A", "A"] + ["Dm", "Bb", "A", "A"])
    pattern = [0, 0, 12, 0, 7, 0, 12, 7]
    for bar, c in enumerate(chords):
        r = chord_root(c, 38)
        for k, iv in enumerate(pattern):
            v = 0.85 if k in (0, 3, 6) else 0.6
            x = bowed(mtof(r + iv), 0.45 * B, v, rng, a=0.006, d=0.08, s=0.4, r=0.06, vib=0.0,
                      bright=1.3, nmax=30)
            mx.add("strings", (bar * 4 + k * 0.5) * B, x, pan=-0.25)
            if bar >= 9:
                mx.add("strings", (bar * 4 + k * 0.5) * B, bowed(mtof(r + iv + 12), 0.4 * B,
                       v * 0.6, rng, a=0.006, d=0.08, s=0.4, r=0.06, vib=0.0, bright=1.2,
                       nmax=25), pan=0.25)
    _battle_drums(mx, bars, B, rng)
    mel1 = ("D4:1.5 A3:0.5 D4:1 E4:1 F4:1.5 E4:0.5 D4:1 C4:1 Bb3:1.5 C4:0.5 D4:1 F4:1 "
            "E4:3 A3:1 D4:1.5 A3:0.5 D4:1 E4:1 F4:1.5 G4:0.5 A4:2 G4:1 F4:1 E4:1 C#4:1 "
            "D4:3 r:1")
    mel2 = ("F4:1.5 D4:0.5 F4:1 Bb4:1 A4:1.5 G4:0.5 E4:1 C4:1 D4:1 F4:1 A4:2 D5:3 A4:1 "
            "Bb4:1.5 A4:0.5 F4:1 D4:1 E4:1.5 F4:0.5 G4:1 C5:1 C#5:2 A4:1 E4:1 A4:4")
    play(mx, "cello", bowed, parse(mel1), B, t0=36 * B, vel=0.85, a=0.04, vib=0.006,
         bright=1.2, pan=0.1)
    play(mx, "cello", bowed, parse(mel2), B, t0=68 * B, vel=0.9, a=0.04, vib=0.006,
         bright=1.3, pan=0.1)
    for bar, c in enumerate(chords[:25]):
        if bar % 2 == 1:
            for m in chord_tones(c, 57, 72)[:3]:
                mx.add("choir", bar * 4 * B, choir(mtof(m), 0.7 * B, 0.7, rng, vowel="a",
                       voices=3, a=0.02, r=0.25), pan=rng.uniform(-0.5, 0.5))
    for b, c, d in merge_chords([(i * 4, c, 4) for i, c in enumerate(chords) if i >= 25]):
        for m in chord_tones(c, 57, 72)[:3]:
            mx.add("choir", b * B, choir(mtof(m), d * B, 0.75, rng, vowel="a", voices=4,
                   a=0.3, r=0.3), pan=rng.uniform(-0.5, 0.5))
    return mx.render(rt=2.0, wet=0.25), -18.0


def track_battle_prelude():
    """Prelude battles: bright and heroic, D major, horns, snare, timpani."""
    bars = 29
    L = 50.0
    B = L / (bars * 4)  # 139.2 BPM
    mx = Mix(L, seed=707)
    rng = mx.rng
    mx.bus("strings", gain=0.5, send=0.18, eq=[biquad("lp", 5000)])
    mx.bus("pad", gain=0.25, send=0.3)
    mx.bus("drums", gain=0.55, send=0.18)
    mx.bus("horn", gain=0.7, send=0.3)
    chords = (["D"] + ["D", "D", "G", "A", "D", "Bm", "G", "A"]
              + ["D", "G", "D", "A", "Bm", "G", "A", "A"]
              + ["G", "A", "D", "Bm", "G", "A", "D", "D"] + ["G", "Em", "A", "A"])
    pattern = [0, 0, 7, 0, 12, 0, 7, 0]
    for bar, c in enumerate(chords):
        r = chord_root(c, 38)
        for k, iv in enumerate(pattern):
            v = 0.85 if k in (0, 4) else 0.6
            for octv, p in ((0, -0.3), (12, 0.3)):
                x = bowed(mtof(r + iv + octv), 0.45 * B, v * (1.0 if octv == 0 else 0.7), rng,
                          a=0.006, d=0.08, s=0.45, r=0.06, vib=0.0, bright=1.1, nmax=30)
                mx.add("strings", (bar * 4 + k * 0.5) * B, x, pan=p)
    pad_chords(mx, "pad", chords, B, 62, 76, vel=0.5, a=0.3, r=0.6, cutoff=2500)
    for bar, c in enumerate(chords):
        b0 = bar * 4
        for beat in (0, 2):
            m = chord_root(c, 38) if beat == 0 else chord_fifth(c, 33)
            mx.add("drums", (b0 + beat) * B, timpani(mtof(m), 0.8 if beat == 0 else 0.6, rng),
                   pan=-0.15)
        for beat in (1, 3):
            mx.add("drums", (b0 + beat) * B, snare(0.7, rng), pan=0.15)
        mx.add("drums", b0 * B, kick(0.6, rng))
        if bar % 4 == 3:
            for k in range(8):
                mx.add("drums", (b0 + 2 + k * 0.25) * B, snare(0.35 + k * 0.05, rng), pan=0.15)
    lead1 = ("D4:1.5 F#4:0.5 A4:2 G4:1 B4:1 D5:2 F#4:1.5 A4:0.5 D5:1 C#5:1 B4:1 A4:1 E4:2 "
             "F#4:1.5 G4:0.5 A4:1 B4:1 G4:1 F#4:1 E4:1 D4:1 E4:1.5 F#4:0.5 G4:1 A4:1 A4:4")
    lead2 = ("B4:1.5 A4:0.5 G4:1 D5:1 C#5:1.5 B4:0.5 A4:1 E5:1 F#5:2 E5:1 D5:1 D5:1 C#5:1 B4:2 "
             "B4:1 C#5:1 D5:1 E5:1 E5:1.5 D5:0.5 C#5:1 A4:1 D5:4")
    play(mx, "horn", horn, parse(lead1), B, t0=36 * B, vel=0.85, pan=0.05)
    play(mx, "horn", horn, parse(lead2), B, t0=68 * B, vel=0.9, pan=0.05)
    play(mx, "horn", horn, parse(lead2), B, t0=68 * B, vel=0.5, transpose=-12, pan=-0.2)
    return mx.render(rt=2.2, wet=0.25), -18.0


def kings_chord(root_m, n=4):
    """Frequencies of a chord stacked in pure 3:2 fifths from a MIDI root."""
    f = mtof(root_m)
    return [f * 1.5 ** k for k in range(n)]


def track_boss():
    """King boss: the Motif of the Kings in cold choir and glass, brass, war
    drums, broken by anvil hits."""
    bars = 34
    L = 55.0
    B = L / (bars * 4)  # 148.4 BPM
    mx = Mix(L, seed=808)
    rng = mx.rng
    mx.bus("choir", gain=0.5, send=0.45)
    mx.bus("glass", gain=0.18, send=0.6)
    mx.bus("brass", gain=0.55, send=0.25, eq=[biquad("lp", 4000)])
    mx.bus("lead", gain=0.6, send=0.3)
    mx.bus("drums", gain=0.6, send=0.15)
    mx.bus("anvil", gain=0.32, send=0.45)
    roots = {"D": nm("D3"), "Eb": nm("Eb3"), "C": nm("C3"), "Bb": nm("Bb2")}

    def kings(beat, root, beats, vel=0.7, broken=False):
        for i, f in enumerate(kings_chord(roots[root])):
            if broken:
                x = choir(f * 2 ** (rng.uniform(-30, 30) / 1200), beats * B, vel, rng, vowel="o",
                          voices=4, det=25, vib=0.02, a=0.5, r=1.0)
            else:
                x = choir(f, beats * B, vel, rng, vowel="o", voices=2, a=0.6, r=1.2, perfect=True)
            mx.add("choir", beat * B, x, pan=(i - 1.5) * 0.3)
            mx.add("glass", beat * B, glass(f * 4, beats * B, 0.6, rng), pan=(1.5 - i) * 0.4)

    # Sections: intro chord, drive, breaking, drive.
    kings(0, "D", 8, 0.75)
    plan = [(8, "D"), (24, "Eb"), (40, "C"), (56, "D")]
    for beat, r in plan:
        kings(beat, r, 16, 0.6)
    for beat, r in ((72, "D"), (80, "Eb"), (88, "D"), (96, "Bb")):
        kings(beat, r, 6, 0.55, broken=True)
    for beat, r in ((104, "D"), (120, "Eb")):
        kings(beat, r, 16, 0.65)
    # Brass ostinato from bar 3, roots following the chords (minor colour).
    brass_roots = {"D": nm("D2"), "Eb": nm("Eb2"), "C": nm("C2"), "Bb": nm("Bb1")}
    sections = [(8, 72, None), (72, 104, None), (104, 136, None)]
    root_at = {}
    for beat, r in plan + [(72, "D"), (80, "Eb"), (88, "D"), (96, "Bb"), (104, "D"), (120, "Eb")]:
        root_at[beat] = r
    keys = sorted(root_at)
    pattern = [0, 0, 12, 0, 3, 0, 7, 0]
    for s0, s1, _ in sections:
        for b in np.arange(s0, s1, 0.5):
            r = root_at[max(k for k in keys if k <= b)]
            k = int(round((b % 4) * 2))
            if 72 <= b < 104 and k % 2 == 1:
                continue  # half-time while the chord breaks
            x = brass(mtof(brass_roots[r] + pattern[k]), 0.4 * B, 0.85 if k in (0, 3, 6) else 0.6,
                      rng, a=0.01, d=0.1, s=0.5, r=0.08, voices=2, bright=0.9)
            mx.add("brass", b * B, x, pan=-0.2 if k % 2 else 0.2)
    motif = "D4:1 A4:1 E5:2 D5:1 A4:1 E4:2"
    motif_eb = "Eb4:1 Bb4:1 F5:2 Eb5:1 Bb4:1 F4:2"
    for beat, spec in ((24, motif), (32, motif_eb), (40, "C4:1 G4:1 D5:2 C5:1 G4:1 D4:2"),
                       (56, motif), (104, motif), (112, motif), (120, motif_eb), (128, motif_eb)):
        play(mx, "lead", brass, parse(spec), B, t0=beat * B, vel=0.85, a=0.03, voices=3,
             bright=0.8, det=4.0, pan=0.05)
    for bar in range(2, bars):
        b0 = bar * 4
        if 18 <= bar < 26:
            for beat in (0, 2.5):
                mx.add("drums", (b0 + beat) * B, taiko(0.9, rng), pan=-0.1)
            continue
        for beat, v in ((0, 0.9), (1.5, 0.7), (2, 0.85), (3, 0.6), (3.5, 0.5)):
            mx.add("drums", (b0 + beat) * B, taiko(v, rng), pan=-0.1)
        for beat in (0.75, 2.75):
            mx.add("drums", (b0 + beat) * B, kick(0.6, rng))
        for beat in (1, 3):
            mx.add("drums", (b0 + beat) * B, snare(0.55, rng), pan=0.2)
        if bar % 4 == 1:
            for k, f0 in enumerate((180, 160, 140, 120)):
                mx.add("drums", (b0 + 3 + k * 0.25) * B, tom(f0, 0.6, rng), pan=0.4 - k * 0.25)
    anvil_beats = [0, 8, 24, 40, 56, 71, 72.5, 75, 79.5, 80, 85, 87.5, 88, 91, 95.5, 96, 99, 103,
                   104, 120]
    for beat in anvil_beats:
        f0 = float(rng.choice([700.0, 830.0, 990.0]))
        mx.add("anvil", beat * B, anvil(f0, 0.85, rng), pan=rng.uniform(-0.6, 0.6))
    return mx.render(rt=3.5, wet=0.32), -18.0


def track_victory():
    """Victory: a restrained sting on one lyre. One-shot, not a loop."""
    L = 5.0
    mx = Mix(L, loop=False, seed=909)
    mx.bus("lyre", gain=0.8, send=0.35)
    rng = mx.rng
    for t, note, v, d in ((0.02, "A3", 0.6, 3.5), (0.30, "D4", 0.65, 3.4), (0.58, "E4", 0.6, 3.2),
                          (1.00, "F#4", 0.7, 3.4), (1.04, "D5", 0.55, 3.4)):
        mx.add("lyre", t, lyre(mtof(nm(note)), d, v, rng), pan=(nm(note) - 64) / 30)
    out = mx.render(rt=2.6, wet=0.35)
    t = np.arange(mx.L) / SR
    out *= np.clip((L - t) / 1.2, 0, 1) ** 1.5  # ease out the last of the tail
    return out, -20.0


def track_campfire():
    """Campfire: solo guitar playing the Way, soft crackle."""
    bars = 16
    L = 60.0
    B = L / (bars * 4)  # 64 BPM
    mx = Mix(L, seed=1010)
    rng = mx.rng
    mx.bus("guitar", gain=0.7, send=0.2)
    mx.bus("melody", gain=0.95, send=0.22)
    mx.bus("fire", gain=0.12, send=0.05, eq=[biquad("hp", 120), biquad("lp", 6000)])
    chords = ["G", "C", "G", "D"] + WAY_CHORDS + ["C", "G", "D", "G"]
    ev = []
    for i, c in enumerate(chords):
        parts = c.split("|")
        if len(parts) == 1:
            ev += fingerpick([c], B, start_beat=i * 4, vel=0.55, top_vel=0.42, lo_bass=40)
        else:  # half bar each
            for j, p in enumerate(parts):
                ev += [e for e in fingerpick([p], B, start_beat=i * 4, vel=0.55,
                                             top_vel=0.42) if i * 4 + j * 2 <= e[0] < i * 4 + j * 2 + 2]
    # Under the melody the arpeggio steps back.
    ev = [(b, m, d, v * (0.75 if 16 <= b < 48 else 1.0)) for b, m, d, v in ev]
    play_vel(mx, "guitar", guitar, ev, B, pan=-0.05, spread=0.25)
    play(mx, "melody", guitar, parse(WAY), B, t0=16 * B, vel=0.8, pan=0.08, legato=1.4)
    play(mx, "melody", guitar, parse("B4:2 A4:1 G4:1 E4:1 G4:1 A4:2 B4:1 A4:1 G4:1 F#4:1 G4:4"),
         B, t0=48 * B, vel=0.6, pan=0.08, legato=1.4)
    # Fire: soft roar and random crackles, all periodic in the loop.
    n = mx.L
    t = np.arange(n) / n
    roar = shape_noise(n, rng, lambda f: 1 / (1 + (f / 500) ** 2))
    roar *= 0.25 * (0.7 + 0.3 * np.sin(TAU * 7 * t) * np.sin(TAU * 11 * t + 1))
    crack = np.zeros(n)
    times = rng.uniform(0, n, int(L * 7))
    for s in times.astype(int):
        ln = int(rng.uniform(0.001, 0.008) * SR)
        burst = rng.standard_normal(ln) * np.exp(-np.arange(ln) / (ln / 4)) * min(3.0, rng.lognormal(0, 0.6))
        idx = (s + np.arange(ln)) % n
        crack[idx] += burst
    crack = filt(crack, biquad("hp", 1500), circular=True)
    crack /= np.max(np.abs(crack))
    mx.add("fire", 0, roar + 0.4 * crack, pan=0.3)
    return mx.render(rt=1.8, wet=0.25), -21.0


TRACKS = {
    "title": (track_title, "cello and a lone voice on the Requiem theme over a low drone, soft string pad and harp"),
    "prelude": (track_prelude, "harp arpeggios, flute and village choir on the Motif of the Way, warm strings, violin, frame drum"),
    "town": (track_town, "finger-picked nylon guitar, wooden flute, harp, soft frame drum"),
    "dry": (track_dry, "low drone, sparse ocarina, distant bells, oud and wind"),
    "gates": (track_gates, "low brass swells, war drum, anvil strikes and a single cello"),
    "battle": (track_battle, "driving low-string ostinato, war drums and toms, cello lead, choir stabs"),
    "battle_prelude": (track_battle_prelude, "string ostinato, snare and timpani, horn lead"),
    "boss": (track_boss, "pure-fifth choir chords with glass shimmer, brass ostinato and lead, war drums, anvil hits"),
    "victory": (track_victory, "a short sting on a solo lyre"),
    "campfire": (track_campfire, "solo nylon guitar playing the Motif of the Way, fire crackle"),
}


def write_ogg(path, stereo):
    data = np.ascontiguousarray(stereo.T.astype("<f4")).tobytes()
    cmd = ["ffmpeg", "-y", "-loglevel", "error", "-fflags", "+bitexact", "-f", "f32le", "-ar", str(SR), "-ac", "2",
           "-i", "-", "-c:a", "libvorbis", "-q:a", "3", "-fflags", "+bitexact",
           "-flags:a", "+bitexact", "-map_metadata", "-1", path]
    subprocess.run(cmd, input=data, check=True)


def main(ids):
    os.makedirs(OUT_DIR, exist_ok=True)
    total = time.time()
    for tid in ids:
        fn, _ = TRACKS[tid]
        t0 = time.time()
        audio, rms_db = fn()
        audio = master(audio, rms_db)
        path = os.path.join(OUT_DIR, tid + ".ogg")
        write_ogg(path, audio)
        peak = 20 * np.log10(np.max(np.abs(audio)) + 1e-12)
        rms = 20 * np.log10(np.sqrt(np.mean(audio ** 2)) + 1e-12)
        print(f"{tid:15s} {audio.shape[1] / SR:6.2f} s  peak {peak:6.2f} dBFS  rms {rms:6.2f} dBFS"
              f"  {os.path.getsize(path) / 1024:7.0f} KiB  {time.time() - t0:5.1f} s render")
    print(f"total render {time.time() - total:.1f} s")


if __name__ == "__main__":
    args = sys.argv[1:] or list(TRACKS)
    unknown = [a for a in args if a not in TRACKS]
    if unknown:
        sys.exit(f"unknown track ids: {unknown}; known: {list(TRACKS)}")
    main(args)
