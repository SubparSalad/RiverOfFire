#!/usr/bin/env python3
"""Offline renderer for the game's sound effects and ambience beds.

Every sound written by this script is original: it is synthesized here from
noise, sine partials and simple physical models, with no recorded or borrowed
material. The project releases these generated files under CC0 (public
domain dedication).

Run from the repository root:

    python3 tools/audio/sfx.py

Needs numpy and the ffmpeg command line tool built with libvorbis.
Output (deterministic, fixed seeds):

    assets/audio/sfx/<id>.wav        16-bit PCM mono 44.1 kHz one-shots, dry,
                                     peaks near -6 dBFS (ids match Sfx.streams)
    assets/audio/ambience/<id>.ogg   44.1 kHz stereo Vorbis, 40 s seamless
                                     loops, RMS near -28 dBFS, no melody

Direction follows docs/design/style-guide.md, "Sound effects": physical,
heavy, dry, low-mid focused, slightly distorted; gifts soft and organic;
UI quiet and tactile. Reverb is added by the engine, never baked in here.
"""

import os
import subprocess
import sys
import tempfile
import wave

import numpy as np

SR = 44100
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SFX_DIR = os.path.join(ROOT, "assets", "audio", "sfx")
AMB_DIR = os.path.join(ROOT, "assets", "audio", "ambience")

PEAK_DB = -6.0
AMB_RMS_DB = -28.0
LOOP_S = 40.0
XFADE_S = 4.0


# --------------------------------------------------------------------------
# Basic building blocks
# --------------------------------------------------------------------------

def db(x):
    return 10.0 ** (x / 20.0)


def to_db(x):
    return 20.0 * np.log10(max(float(x), 1e-12))


def ns(dur):
    return int(round(dur * SR))


def t_axis(dur):
    return np.arange(ns(dur)) / SR


def place(dst, src, at, gain=1.0):
    """Add src into dst starting at time `at` (seconds), clipped to dst."""
    i = int(round(at * SR))
    if i >= len(dst) or i + len(src) <= 0:
        return dst
    s0 = max(0, -i)
    i0 = max(0, i)
    n = min(len(dst) - i0, len(src) - s0)
    dst[i0:i0 + n] += gain * src[s0:s0 + n]
    return dst


def sat(x, drive):
    """Soft tanh saturation, unity gain for small signals."""
    return np.tanh(drive * x) / drive


def env_ad(n, attack, decay_tau, sr=SR):
    t = np.arange(n) / sr
    a = np.clip(t / max(attack, 1e-5), 0.0, 1.0)
    return a * np.exp(-np.maximum(t - attack, 0.0) / decay_tau)


def smooth_random(rng, n, step_s, lo=0.0, hi=1.0):
    """Slow random control signal: random points every step_s, cosine-joined."""
    k = int(n / (step_s * SR)) + 3
    pts = rng.uniform(lo, hi, k)
    pos = np.arange(n) / (step_s * SR)
    i = pos.astype(int)
    f = pos - i
    w = 0.5 - 0.5 * np.cos(np.pi * f)
    return pts[i] * (1 - w) + pts[i + 1] * w


# --- frequency-domain shaping (zero phase; used on noise before enveloping)

def _freqs(n):
    return np.fft.rfftfreq(n, 1.0 / SR)


def spec_filter(x, gain_fn):
    """Filter x with a magnitude response gain_fn(freq_array)."""
    n = len(x)
    X = np.fft.rfft(x)
    f = _freqs(n)
    X *= gain_fn(f)
    return np.fft.irfft(X, n)


def g_lp(fc, order=2):
    return lambda f: 1.0 / np.sqrt(1.0 + (f / fc) ** (2 * order))


def g_hp(fc, order=2):
    return lambda f: 1.0 / np.sqrt(1.0 + (fc / np.maximum(f, 1e-3)) ** (2 * order))


def g_bp(fc, q):
    def g(f):
        r = np.maximum(f, 1e-3) / fc
        return 1.0 / np.sqrt(1.0 + (q * (r - 1.0 / r)) ** 2)
    return g


def g_mul(*gs):
    def g(f):
        out = np.ones_like(f)
        for gg in gs:
            out = out * gg(f)
        return out
    return g


def g_sum(*pairs):
    """Sum of (weight, gain_fn) pairs."""
    def g(f):
        out = np.zeros_like(f)
        for w, gg in pairs:
            out = out + w * gg(f)
        return out
    return g


def g_tilt(slope_db_per_oct, ref=1000.0):
    """Spectral tilt: -3 dB/oct is pink, -6 dB/oct is brown."""
    return lambda f: (np.maximum(f, 10.0) / ref) ** (slope_db_per_oct / 6.0206)


def noise(rng, n, gain_fn=None):
    x = rng.standard_normal(n)
    if gain_fn is not None:
        x = spec_filter(x, gain_fn)
    return x / (np.std(x) + 1e-12)


def fftconv(a, b):
    n = len(a) + len(b) - 1
    m = 1 << (n - 1).bit_length()
    return np.fft.irfft(np.fft.rfft(a, m) * np.fft.rfft(b, m), m)[:n]


# --- causal filters (time domain), for transients and swept filters

def onepole_lp(x, fc):
    a = np.exp(-2.0 * np.pi * fc / SR)
    y = np.empty_like(x)
    s = 0.0
    b = 1.0 - a
    for i, v in enumerate(x.tolist()):
        s = b * v + a * s
        y[i] = s
    return y


def biquad(x, b0, b1, b2, a1, a2):
    y = np.empty(len(x))
    x1 = x2 = y1 = y2 = 0.0
    for i, v in enumerate(x.tolist()):
        o = b0 * v + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        x2, x1, y2, y1 = x1, v, y1, o
        y[i] = o
    return y


def biquad_hp(x, fc, q=0.707):
    w = 2 * np.pi * fc / SR
    al = np.sin(w) / (2 * q)
    c = np.cos(w)
    a0 = 1 + al
    return biquad(x, (1 + c) / 2 / a0, -(1 + c) / a0, (1 + c) / 2 / a0,
                  -2 * c / a0, (1 - al) / a0)


def svf_bandpass_swept(x, fc_curve, q):
    """State-variable band-pass whose centre follows fc_curve (per sample)."""
    y = np.empty(len(x))
    low = band = 0.0
    damp = 1.0 / q
    fcs = np.clip(2.0 * np.sin(np.pi * np.minimum(fc_curve, SR / 6) / SR), 0, 1.0).tolist()
    for i, v in enumerate(x.tolist()):
        f = fcs[i]
        low += f * band
        high = v - low - damp * band
        band += f * high
        y[i] = band
    return y


# --- resonators and voices

def modes(dur, parts, seed=0, jitter=0.0):
    """Sum of damped sines. parts: list of (freq, amp, decay_tau_s)."""
    t = t_axis(dur)
    rng = np.random.default_rng(seed)
    out = np.zeros_like(t)
    for f, a, tau in parts:
        f = f * (1.0 + jitter * rng.uniform(-1, 1))
        ph = rng.uniform(0, 2 * np.pi)
        out += a * np.exp(-t / tau) * np.sin(2 * np.pi * f * t + ph)
    return out


def click(rng, dur, hp=2000.0, tau=0.002):
    n = ns(dur)
    x = noise(rng, n, g_hp(hp, 2))
    return x * np.exp(-np.arange(n) / SR / tau)


def bell_tone(f, dur, seed=0, bright=1.0, decay=1.0):
    """A small cast bell: inharmonic partials, the higher ones dying sooner."""
    ratios = [(0.5, 0.35, 0.9), (1.0, 1.0, 0.75), (1.19, 0.55, 0.55),
              (1.5, 0.35, 0.45), (2.0, 0.6 * bright, 0.35),
              (2.51, 0.3 * bright, 0.25), (3.01, 0.22 * bright, 0.18),
              (4.17, 0.15 * bright, 0.12), (5.43, 0.08 * bright, 0.08)]
    parts = []
    for r, a, tau in ratios:
        fr = f * r
        if fr < SR / 2.3:
            parts.append((fr, a, tau * decay))
            parts.append((fr * 1.0021, a * 0.4, tau * decay))  # slight beating
    x = modes(dur, parts, seed=seed)
    rng = np.random.default_rng(seed + 99)
    strike = click(rng, dur, hp=3000, tau=0.0015)
    return x + 0.25 * strike


FORMANTS_AH = [(730, 1.0, 80), (1090, 0.55, 100), (2440, 0.25, 150), (3300, 0.1, 200)]


def formant_gain(formants):
    def g(f):
        out = np.zeros_like(np.asarray(f, dtype=float))
        for fc, a, bw in formants:
            out = out + a / (1.0 + ((f - fc) / (bw / 2.0)) ** 2)
        return out
    return g


def voice_ah(f0, dur, seed, vib_hz=5.2, vib_depth=0.006, breath=0.25,
             formants=FORMANTS_AH, tilt=0.8):
    """An open 'ah' vowel: harmonics weighted by vowel formants, plus breath."""
    rng = np.random.default_rng(seed)
    t = t_axis(dur)
    n = len(t)
    drift = smooth_random(rng, n, 0.25, -1, 1) * 0.003
    vib = vib_depth * np.sin(2 * np.pi * vib_hz * t + rng.uniform(0, 6.28))
    vib *= np.clip(t / 0.35, 0, 1)  # vibrato grows in, as a singer's does
    finst = f0 * (1.0 + vib + drift)
    phase = 2 * np.pi * np.cumsum(finst) / SR
    g = formant_gain(formants)
    out = np.zeros(n)
    k = 1
    while k * f0 < 6000:
        out += (g(np.array([k * f0]))[0] + 0.02) / k ** tilt * np.sin(k * phase)
        k += 1
    out /= np.max(np.abs(out)) + 1e-9
    b = noise(rng, n, g_mul(g, g_hp(300)))
    return out + breath * b * 0.5


# --- finishing

def finish(x, peak_db=PEAK_DB, drive=1.5, fade_in_ms=0.4, fade_out_ms=12.0,
           trim_db=-60.0):
    x = np.asarray(x, dtype=float)
    x = x - np.mean(x)
    x = biquad_hp(x, 28.0, 0.6)          # keep the bottom clean of DC/sub rumble
    x = x / (np.max(np.abs(x)) + 1e-12)
    if drive > 0:
        x = sat(x * drive, 1.0)          # gentle grit, per the style guide
        x = x / (np.max(np.abs(x)) + 1e-12)
    a = np.abs(x)
    thr = db(trim_db)
    idx = np.nonzero(a > thr)[0]
    if len(idx):
        start = max(0, idx[0] - int(0.0005 * SR))
        x = x[start:idx[-1] + 1]
    nfi = max(1, int(fade_in_ms * SR / 1000))
    nfo = max(1, int(fade_out_ms * SR / 1000))
    x[:nfi] *= np.linspace(0, 1, nfi)
    x[-nfo:] *= np.linspace(1, 0, nfo) ** 2
    return x / (np.max(np.abs(x)) + 1e-12) * db(peak_db)


def write_wav(path, x):
    pcm = np.clip(np.round(x * 32767), -32768, 32767).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


# --------------------------------------------------------------------------
# One-shots
# --------------------------------------------------------------------------

def sfx_ring():
    """Stand Firm: a hammer on an anvil, bright metallic ring."""
    dur = 1.15
    rng = np.random.default_rng(101)
    # Anvil horn modes: thick steel block, inharmonic, a few long bright ones.
    f0 = 612.0
    parts = [(f0, 0.8, 0.22), (f0 * 2.73, 1.0, 0.45), (f0 * 4.11, 0.7, 0.5),
             (f0 * 5.36, 0.55, 0.38), (f0 * 6.94, 0.35, 0.3),
             (f0 * 8.81, 0.25, 0.22), (f0 * 2.73 * 1.004, 0.5, 0.5),
             (f0 * 4.11 * 0.997, 0.35, 0.55)]
    body = modes(dur, parts, seed=11)
    n = len(body)
    strike = click(rng, dur, hp=1500, tau=0.003)
    thunk = modes(dur, [(150, 1.0, 0.03), (95, 0.8, 0.05)], seed=12)
    x = body * 0.6 + strike * 0.9 + thunk * 0.7
    return finish(x, drive=1.8)


def sfx_scrape():
    """Warning flash: a short blade-on-iron scrape (stick-slip friction)."""
    dur = 0.22
    rng = np.random.default_rng(202)
    n = ns(dur)
    t = np.arange(n) / SR
    # stick-slip pulse train, rate rising as the blade drags
    rate = 140 + 380 * (t / dur) + 60 * rng.standard_normal(n).cumsum() / np.sqrt(n)
    ph = np.cumsum(rate) / SR
    pulses = np.zeros(n)
    hits = np.nonzero(np.diff(np.floor(ph)) > 0)[0]
    pulses[hits] = rng.uniform(0.4, 1.0, len(hits))
    res = modes(0.03, [(1850, 1.0, 0.006), (2930, 0.8, 0.005),
                       (4120, 0.6, 0.004), (5650, 0.4, 0.003)], seed=21)
    grind = fftconv(pulses, res)[:n]
    hiss = noise(rng, n, g_mul(g_bp(3200, 1.2)))
    env = np.clip(t / 0.015, 0, 1) * np.exp(-t / 0.09) * (1 + 0.3 * np.sin(2 * np.pi * 31 * t))
    x = (grind / (np.max(np.abs(grind)) + 1e-9) + 0.35 * hiss) * env
    return finish(x, drive=2.2)


def sfx_break():
    """Ward Break: iron cracking apart over a low thump."""
    dur = 0.75
    rng = np.random.default_rng(303)
    n = ns(dur)
    t = np.arange(n) / SR
    # Low thump: a dropping sine
    f = 115 * np.exp(-t / 0.12) + 42
    thump = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.18)
    thump += 0.5 * noise(rng, n, g_lp(180, 2)) * np.exp(-t / 0.06)
    # Cracks: a burst of impulses, each ringing an iron plate's modes
    exc = np.zeros(n)
    times = np.sort(np.concatenate([[0.0, 0.004, 0.011], rng.uniform(0.015, 0.16, 9)]))
    for k, tc in enumerate(times):
        i = int(tc * SR)
        exc[i] += rng.uniform(0.5, 1.0) * (1.0 if k < 3 else 0.6)
    plate = modes(0.4, [(523, 0.5, 0.12), (831, 0.8, 0.1), (1290, 0.7, 0.08),
                        (1975, 0.6, 0.06), (2870, 0.45, 0.05), (4130, 0.3, 0.03)], seed=31)
    crack = fftconv(exc, plate)[:n]
    crack /= np.max(np.abs(crack)) + 1e-9
    grit = noise(rng, n, g_hp(1500)) * np.minimum(1, fftconv(exc, np.exp(-np.arange(400) / 60.0))[:n])
    x = 1.0 * thump + 0.7 * crack + 0.35 * grit
    return finish(x, drive=2.5)


def sfx_bell():
    """Confirm / Prayer filling: one small bell."""
    x = bell_tone(1318.5, 1.25, seed=404, bright=0.9, decay=1.3)
    return finish(x, drive=1.1, fade_out_ms=40)


def sfx_hit():
    """Weapon impact: crack transient, thud body, short debris tail."""
    dur = 0.28
    rng = np.random.default_rng(505)
    n = ns(dur)
    t = np.arange(n) / SR
    crack = click(rng, dur, hp=2500, tau=0.0025)
    f = 170 * np.exp(-t / 0.03) + 58
    thud = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.07)
    thud += 0.6 * noise(rng, n, g_bp(240, 1.0)) * np.exp(-t / 0.025)
    clang = modes(dur, [(880, 0.4, 0.05), (1410, 0.3, 0.04), (2230, 0.2, 0.03)], seed=51)
    debris = np.zeros(n)
    for _ in range(14):
        tc = rng.uniform(0.02, 0.2)
        g = noise(rng, int(0.012 * SR), g_bp(rng.uniform(1500, 5000), 2.0))
        g *= np.hanning(len(g)) * np.exp(-tc / 0.08)
        place(debris, g, tc, rng.uniform(0.2, 0.5))
    x = 0.9 * crack + 1.0 * thud + 0.35 * clang + 0.5 * debris
    return finish(x, drive=3.0)


def sfx_gift():
    """A gift resolving: bowed glass and a warm 'ah', with two small bells."""
    dur = 1.15
    rng = np.random.default_rng(606)
    t = t_axis(dur)
    n = len(t)
    swell = np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 1.5
    # bowed glass: a few pure partials with slow beating, a bowing rasp
    glass = np.zeros(n)
    for f, a in [(587.3, 1.0), (880.0, 0.6), (1174.7, 0.35), (1761.0, 0.12)]:
        glass += a * np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) * (
            1 + 0.15 * np.sin(2 * np.pi * rng.uniform(2.5, 4.0) * t))
    rasp = noise(rng, n, g_bp(880, 6)) * 0.08
    ah = voice_ah(293.7, dur, 61, breath=0.35) + 0.7 * voice_ah(440.0, dur, 62, breath=0.35)
    bells = np.zeros(n)
    place(bells, bell_tone(2349.3, 0.8, seed=63, bright=0.6), 0.18, 0.5)
    place(bells, bell_tone(3136.0, 0.7, seed=64, bright=0.5), 0.36, 0.35)
    x = (0.5 * glass + rasp + 0.35 * ah) * swell + bells * 0.35
    return finish(x, drive=0.8, fade_out_ms=60)


def sfx_slam():
    """Huge gates slamming: low boom, iron bands rattling, timber groan."""
    dur = 1.45
    rng = np.random.default_rng(707)
    n = ns(dur)
    t = np.arange(n) / SR
    f = 75 * np.exp(-t / 0.2) + 31
    boom = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.45)
    body = noise(rng, n, g_lp(220, 3)) * np.exp(-t / 0.22)
    timber = modes(dur, [(112, 0.8, 0.3), (178, 0.6, 0.22), (263, 0.5, 0.16),
                         (409, 0.35, 0.1), (612, 0.2, 0.07)], seed=71)
    impact = click(rng, dur, hp=600, tau=0.008)
    rattle = np.zeros(n)
    for k in range(9):
        tc = 0.05 + k * 0.035 + rng.uniform(0, 0.02)
        r = modes(0.12, [(rng.uniform(700, 900), 0.5, 0.03),
                         (rng.uniform(1500, 1900), 0.4, 0.02)], seed=72 + k)
        place(rattle, r, tc, 0.6 * np.exp(-k / 3.0))
    x = 1.0 * boom + 0.6 * body + 0.5 * timber + 0.5 * impact + 0.35 * rattle
    return finish(x, drive=3.0, fade_out_ms=60)


def sfx_tick():
    """UI cursor: a quill nib tick."""
    rng = np.random.default_rng(808)
    dur = 0.045
    n = ns(dur)
    a = click(rng, dur, hp=3500, tau=0.0012)
    b = click(rng, dur, hp=5000, tau=0.0008)
    x = a + np.roll(b, int(0.009 * SR)) * 0.4
    x += 0.4 * modes(dur, [(2900, 1.0, 0.004)], seed=81)
    return finish(x, drive=0.0, fade_out_ms=5)


def sfx_open():
    """Menu open: a parchment sheet sliding out, crinkling a little."""
    dur = 0.32
    rng = np.random.default_rng(909)
    n = ns(dur)
    t = np.arange(n) / SR
    slide = noise(rng, n, g_mul(g_bp(2600, 0.7), g_lp(7000)))
    crinkle = np.ones(n) + 1.5 * (rng.uniform(0, 1, n) > 0.997)
    crinkle = np.convolve(crinkle, np.ones(60) / 60, "same")
    env = (t / 0.06) ** 1.0 * np.exp(-t / 0.08)
    env = np.minimum(env, 1.0)
    thump = noise(rng, n, g_lp(400, 2)) * np.exp(-np.maximum(t - 0.2, 0) / 0.02) * (t > 0.2)
    x = slide * env * crinkle + 0.4 * thump
    return finish(x, drive=0.5, fade_out_ms=20)


def sfx_coin():
    """Purchase: a few coins dropped into a palm."""
    dur = 0.38
    rng = np.random.default_rng(1001)
    n = ns(dur)
    x = np.zeros(n)
    times = [0.0, 0.045, 0.072, 0.13, 0.19]
    for k, tc in enumerate(times):
        base = rng.uniform(2900, 3600)
        c = modes(0.25, [(base, 1.0, 0.07), (base * 1.53, 0.7, 0.05),
                         (base * 2.21, 0.45, 0.035), (base * 0.71, 0.3, 0.04)], seed=110 + k)
        c += 0.4 * click(rng, 0.25, hp=4000, tau=0.001)
        place(x, c, tc, 0.85 ** k)
    t = np.arange(n) / SR
    pouch = noise(rng, n, g_lp(300, 2)) * np.exp(-t / 0.02)
    return finish(x + 0.4 * pouch, drive=1.2, fade_out_ms=30)


def sfx_cancel():
    """UI cancel: a dull knock on wood."""
    rng = np.random.default_rng(1102)
    dur = 0.13
    x = modes(dur, [(215, 1.0, 0.03), (530, 0.6, 0.018), (980, 0.3, 0.01),
                    (1520, 0.15, 0.006)], seed=112)
    x += 0.5 * click(rng, dur, hp=800, tau=0.0025)
    x = spec_filter(x, g_lp(2500, 1))
    return finish(x, drive=1.5, fade_out_ms=15)


def sfx_swing():
    """Weapon whoosh: air torn by a blade, swept band-pass."""
    dur = 0.27
    rng = np.random.default_rng(1203)
    n = ns(dur)
    t = np.arange(n) / SR
    u = t / dur
    fc = 260 + 1150 * np.sin(np.pi * np.clip(u * 1.15, 0, 1)) ** 2
    src = rng.standard_normal(n)
    x = svf_bandpass_swept(src, fc, 2.2)
    x += 0.3 * svf_bandpass_swept(rng.standard_normal(n), fc * 0.5, 1.5)
    env = np.sin(np.pi * np.clip(u, 0, 1)) ** 2.2
    return finish(x * env, drive=1.0, fade_out_ms=20)


def sfx_heal():
    """Healing gift: a breathy choir 'ah' swelling, then a chime."""
    dur = 1.1
    t = t_axis(dur)
    n = len(t)
    choir = np.zeros(n)
    for k, (f, a) in enumerate([(220.0, 1.0), (329.6, 0.8), (440.0, 0.7), (554.4, 0.45)]):
        for d in (-1, 1):
            choir += a * voice_ah(f * (1 + d * 0.004), dur, 130 + 2 * k + (d > 0),
                                  breath=0.6, vib_depth=0.007)
    choir /= np.max(np.abs(choir)) + 1e-9
    swell = np.clip(t / 0.45, 0, 1) ** 1.5 * np.clip((dur - t) / 0.5, 0, 1)
    chime = np.zeros(n)
    place(chime, bell_tone(1760.0, 0.75, seed=139, bright=0.7), 0.4, 1.0)
    place(chime, bell_tone(2637.0, 0.6, seed=140, bright=0.5), 0.47, 0.5)
    x = choir * swell * 0.8 + chime * 0.3
    return finish(x, drive=0.8, fade_out_ms=60)


def sfx_enemy_down():
    """An enemy falls: heavy body drop, armour shift, a last breath out."""
    dur = 0.85
    rng = np.random.default_rng(1404)
    n = ns(dur)
    t = np.arange(n) / SR
    drop = np.zeros(n)
    for tc, g in [(0.0, 1.0), (0.11, 0.45)]:
        tt = t_axis(0.3)
        f = 95 * np.exp(-tt / 0.04) + 42
        d = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-tt / 0.08)
        d += 0.7 * noise(rng, len(tt), g_lp(300, 2)) * np.exp(-tt / 0.03)
        place(drop, d, tc, g)
    gear = np.zeros(n)
    for k in range(5):
        g = modes(0.08, [(rng.uniform(900, 1400), 0.5, 0.02), (rng.uniform(2000, 2600), 0.3, 0.012)], seed=141 + k)
        place(gear, g, rng.uniform(0.005, 0.14), 0.3)
    # exhale: noise through a falling vowel-ish band, fading away
    fc = 1100 * np.exp(-t / 0.5) + 450
    breath = svf_bandpass_swept(rng.standard_normal(n), fc, 1.6)
    breath /= np.max(np.abs(breath)) + 1e-9
    benv = np.clip((t - 0.08) / 0.08, 0, 1) * np.exp(-np.maximum(t - 0.16, 0) / 0.22)
    x = 1.0 * drop + 0.4 * gear + 0.35 * breath * benv
    return finish(x, drive=2.2, fade_out_ms=60)


def sfx_step():
    """One footstep on dusty stone: heel thud and grit."""
    dur = 0.13
    rng = np.random.default_rng(1505)
    n = ns(dur)
    t = np.arange(n) / SR
    heel = np.sin(2 * np.pi * np.cumsum(110 * np.exp(-t / 0.02) + 70) / SR) * np.exp(-t / 0.025)
    heel += 0.6 * noise(rng, n, g_bp(350, 1.0)) * np.exp(-t / 0.015)
    grit = np.zeros(n)
    for _ in range(18):
        g = noise(rng, int(0.003 * SR), g_hp(2500))
        place(grit, g * np.hanning(len(g)), rng.uniform(0.0, 0.08), rng.uniform(0.1, 0.35))
    dust = noise(rng, n, g_bp(1800, 0.8)) * np.exp(-t / 0.03) * 0.25
    return finish(heel + grit + dust, drive=1.6, fade_out_ms=15)


def sfx_loot():
    """Item pickup: a bright metallic chime, two quick strikes."""
    dur = 0.45
    x = np.zeros(ns(dur))
    place(x, bell_tone(1975.5, 0.45, seed=161, bright=1.2, decay=0.5), 0.0, 0.8)
    place(x, bell_tone(2960.0, 0.38, seed=162, bright=1.2, decay=0.45), 0.065, 1.0)
    return finish(x, drive=1.2, fade_out_ms=40)


ONE_SHOTS = {
    "ring": sfx_ring, "scrape": sfx_scrape, "break": sfx_break, "bell": sfx_bell,
    "hit": sfx_hit, "gift": sfx_gift, "slam": sfx_slam, "tick": sfx_tick,
    "open": sfx_open, "coin": sfx_coin, "cancel": sfx_cancel, "swing": sfx_swing,
    "heal": sfx_heal, "enemy_down": sfx_enemy_down, "step": sfx_step, "loot": sfx_loot,
}


# --------------------------------------------------------------------------
# Ambience beds (stereo, rendered long and crossfaded into a seamless loop)
# --------------------------------------------------------------------------

RENDER_S = LOOP_S + XFADE_S


def pan(x, p):
    """Equal-power pan, p in [-1, 1]. Returns (2, n)."""
    a = (p + 1) * np.pi / 4
    return np.stack([x * np.cos(a), x * np.sin(a)])


def stereo_bed(rng, n, gain_fn, width=0.6):
    """Noise bed with a shared centre and independent sides."""
    c = noise(rng, n, gain_fn)
    l = noise(rng, n, gain_fn)
    r = noise(rng, n, gain_fn)
    return np.stack([c * (1 - width) + l * width, c * (1 - width) + r * width])


def add_event(buf, mono, at, p, gain):
    st = pan(mono, p)
    place(buf[0], st[0], at, gain)
    place(buf[1], st[1], at, gain)


def event_times(rng, total, mean_gap, min_gap):
    out, t = [], rng.uniform(0, mean_gap)
    while t < total:
        out.append(t)
        t += max(min_gap, rng.exponential(mean_gap))
    return out


def wind_layer(rng, n, centres, gust_step, depth=0.7, width=0.7):
    """Wind as fixed resonant bands faded in and out by slow random gusts."""
    out = np.zeros((2, n))
    for fc, q, w in centres:
        bed = stereo_bed(rng, n, g_bp(fc, q), width)
        gust = smooth_random(rng, n, gust_step, 1 - depth, 1.0) ** 2
        out += w * bed * gust
    return out


def bird_chirp(rng):
    """A tiny synthetic bird call: a few short frequency-modulated syllables."""
    syl = rng.integers(2, 6)
    base = rng.uniform(2600, 4800)
    parts = []
    for _ in range(syl):
        d = rng.uniform(0.03, 0.09)
        t = t_axis(d)
        shape = rng.choice(["up", "down", "trill"])
        u = t / d
        if shape == "up":
            f = base * (0.8 + 0.5 * u)
        elif shape == "down":
            f = base * (1.3 - 0.5 * u)
        else:
            f = base * (1 + 0.12 * np.sin(2 * np.pi * rng.uniform(40, 70) * t))
        s = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * u) ** 2
        parts.append(s)
        parts.append(np.zeros(int(rng.uniform(0.02, 0.07) * SR)))
        base *= rng.uniform(0.85, 1.15)
    return np.concatenate(parts)


def distant(x, fc=1500.0):
    return spec_filter(x, g_lp(fc, 2))


def strike(freqs, dur, seed, tau=0.25):
    rng = np.random.default_rng(seed)
    parts = [(f, rng.uniform(0.5, 1.0), tau * rng.uniform(0.5, 1.2)) for f in freqs]
    x = modes(dur, parts, seed=seed)
    x += 0.5 * click(rng, dur, hp=1000, tau=0.003)
    return x


def amb_meadow():
    rng = np.random.default_rng(2001)
    n = ns(RENDER_S)
    buf = np.zeros((2, n))
    # wind through grass: broad soft band plus airy rustle that follows gusts
    gust = smooth_random(rng, n, 2.5, 0.35, 1.0)
    buf += stereo_bed(rng, n, g_mul(g_bp(500, 0.5), g_tilt(-2)), 0.7) * gust ** 2 * 0.6
    rustle = stereo_bed(rng, n, g_mul(g_hp(1800), g_lp(7000)), 0.9)
    flutter = smooth_random(rng, n, 0.12, 0.3, 1.0)
    buf += rustle * (gust ** 3) * flutter * 0.25
    # far brook: steady burble band with tiny bubbles, pulled left
    brook = stereo_bed(rng, n, g_mul(g_bp(900, 0.8), g_lp(2500)), 0.4)
    brook *= smooth_random(rng, n, 0.08, 0.7, 1.0)
    buf[0] += 0.22 * brook[0]
    buf[1] += 0.12 * brook[1]
    for tc in event_times(rng, RENDER_S, 0.05, 0.01):
        d = rng.uniform(0.008, 0.025)
        tt = t_axis(d)
        f = rng.uniform(500, 1300) * (1 + 0.8 * tt / d)
        b = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * tt / d)
        add_event(buf, distant(b, 2000), tc, rng.uniform(-0.8, -0.3), rng.uniform(0.01, 0.04))
    # sparse birdsong, random pitches (no tune), scattered in the field
    for tc in event_times(rng, RENDER_S, 3.2, 1.2):
        c = bird_chirp(rng)
        add_event(buf, distant(c, rng.uniform(4000, 9000)), tc,
                  rng.uniform(-0.9, 0.9), rng.uniform(0.04, 0.12))
    return buf


def amb_town():
    rng = np.random.default_rng(2002)
    n = ns(RENDER_S)
    buf = np.zeros((2, n))
    buf += wind_layer(rng, n, [(300, 0.6, 0.5), (900, 0.8, 0.2)], 3.0, 0.6)
    # far murmur: several voice-shaped noise bands chopped at syllable rate
    for k in range(6):
        fc = rng.uniform(350, 700)
        v = noise(rng, n, g_mul(g_bp(fc, 2.0), g_lp(1200, 2)))
        syll = smooth_random(rng, n, rng.uniform(0.12, 0.22), 0, 1) ** 3
        phrase = smooth_random(rng, n, rng.uniform(1.5, 3.0), 0, 1) ** 2
        add_event(buf, v * syll * phrase, 0.0, rng.uniform(-0.7, 0.7), 0.18)
    # occasional far hammer on a smith's anvil (a few blows) and cart knocks
    for tc in event_times(rng, RENDER_S, 9.0, 5.0):
        if rng.uniform() < 0.55:
            blows = rng.integers(2, 5)
            f0 = rng.uniform(800, 1000)
            p = rng.uniform(-0.8, 0.8)
            for b in range(blows):
                s = strike([f0, f0 * 2.7, f0 * 4.1, f0 * 5.4], 0.5, int(tc * 100) + b, 0.12)
                add_event(buf, distant(s, 1800), tc + b * rng.uniform(0.55, 0.75), p, 0.08)
        else:
            p = rng.uniform(-0.9, 0.9)
            for b in range(rng.integers(3, 7)):
                s = strike([rng.uniform(150, 260), rng.uniform(400, 600)], 0.25,
                           int(tc * 100) + 50 + b, 0.04)
                add_event(buf, distant(s, 900), tc + b * rng.uniform(0.09, 0.2), p,
                          rng.uniform(0.06, 0.12))
    return buf


def amb_wind_dry():
    rng = np.random.default_rng(2003)
    n = ns(RENDER_S)
    buf = np.zeros((2, n))
    gust = smooth_random(rng, n, 3.5, 0.15, 1.0)
    low = stereo_bed(rng, n, g_mul(g_lp(350, 2), g_hp(40, 2), g_tilt(-3)), 0.6)
    buf += low * (0.3 + 0.7 * gust ** 2)
    # hollow moan: a few narrow bands drifting in and out with the gusts
    buf += wind_layer(rng, n, [(180, 6, 0.35), (260, 7, 0.3), (410, 8, 0.2)], 2.2, 0.95) * gust
    # sand hiss lifting with the strongest gusts
    sand = stereo_bed(rng, n, g_mul(g_hp(3000, 2), g_lp(11000)), 0.9)
    grain = smooth_random(rng, n, 0.04, 0.4, 1.0)
    buf += sand * np.clip(gust - 0.4, 0, 1) ** 2 * grain * 0.9
    # a rare far bell, carried on the wind
    for tc in [7.5, 26.0]:
        b = bell_tone(rng.uniform(420, 520), 3.0, seed=int(tc), bright=0.5, decay=4.0)
        add_event(buf, distant(b, 1200), tc, rng.uniform(-0.6, 0.6), 0.03)
    return buf


def chain_creak(rng, dur):
    """Iron chain creak: friction pulses through a link's resonance."""
    n = ns(dur)
    t = np.arange(n) / SR
    rate = rng.uniform(18, 35) * (1 + 0.4 * np.sin(np.pi * t / dur))
    ph = np.cumsum(rate) / SR
    exc = np.zeros(n)
    hits = np.nonzero(np.diff(np.floor(ph)) > 0)[0]
    exc[hits] = rng.uniform(0.5, 1, len(hits))
    f0 = rng.uniform(600, 1100)
    res = modes(0.05, [(f0, 1, 0.012), (f0 * 1.9, 0.6, 0.008), (f0 * 3.3, 0.3, 0.005)],
                seed=int(f0))
    x = fftconv(exc, res)[:n]
    return x * np.sin(np.pi * t / dur)


def amb_furnace():
    rng = np.random.default_rng(2004)
    n = ns(RENDER_S)
    buf = np.zeros((2, n))
    # deep rumble
    buf += stereo_bed(rng, n, g_mul(g_lp(70, 3), g_hp(22, 2)), 0.4) * \
        smooth_random(rng, n, 4.0, 0.6, 1.0) * 1.0
    # furnace roar: turbulent low-mid band with fast flicker
    roar = stereo_bed(rng, n, g_mul(g_bp(220, 0.7), g_tilt(-3)), 0.6)
    flick = smooth_random(rng, n, 0.07, 0.6, 1.0) * smooth_random(rng, n, 1.8, 0.6, 1.0)
    buf += roar * flick * 0.7
    # fire crackle
    for tc in event_times(rng, RENDER_S, 0.35, 0.03):
        c = click(rng, 0.02, hp=rng.uniform(1500, 3000), tau=0.0015)
        add_event(buf, distant(c, 5000), tc, rng.uniform(-0.8, 0.8), rng.uniform(0.02, 0.08))
    # rare far metal clank and chain creak
    for tc in [5.0, 19.0, 33.0]:
        f0 = rng.uniform(300, 420)
        s = strike([f0, f0 * 2.6, f0 * 4.3, f0 * 6.1], 1.2, int(tc * 7), 0.3)
        add_event(buf, distant(s, 1200), tc + rng.uniform(0, 2), rng.uniform(-0.8, 0.8), 0.12)
    for tc in [12.0, 28.0]:
        c = chain_creak(rng, rng.uniform(0.8, 1.4))
        add_event(buf, distant(c, 2200), tc + rng.uniform(0, 2), rng.uniform(-0.9, 0.9), 0.05)
    return buf


AMBIENCE = {
    "meadow": amb_meadow, "town": amb_town, "wind_dry": amb_wind_dry,
    "furnace": amb_furnace,
}


def make_loop(buf):
    """Crossfade the render's overflow into its start: a seamless LOOP_S loop."""
    L = int(LOOP_S * SR)
    X = int(XFADE_S * SR)
    out = buf[:, :L].copy()
    w = np.linspace(0, np.pi / 2, X)
    fin, fout = np.sin(w), np.cos(w)  # equal power: the parts are uncorrelated
    out[:, :X] = buf[:, :X] * fin + buf[:, L:L + X] * fout
    out -= out.mean(axis=1, keepdims=True)
    rms = np.sqrt(np.mean(out ** 2))
    out *= db(AMB_RMS_DB) / rms
    pk = np.max(np.abs(out))
    if pk > db(-3.0):                   # keep rare events from clipping
        out = np.tanh(out / db(-3.0)) * db(-3.0)
    return out


def write_ogg(path, st):
    pcm = np.clip(np.round(st.T * 32767), -32768, 32767).astype("<i2")
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        tmp_path = tmp.name
    try:
        with wave.open(tmp_path, "wb") as w:
            w.setnchannels(2)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes(pcm.tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp_path,
                        "-c:a", "libvorbis", "-q:a", "2", "-ar", str(SR),
                        "-map_metadata", "-1", "-fflags", "+bitexact",
                        "-flags:a", "+bitexact", "-serial_offset", "1", path],
                       check=True)
    finally:
        os.remove(tmp_path)


# --------------------------------------------------------------------------

def stats(x):
    return np.max(np.abs(x)), np.sqrt(np.mean(np.asarray(x) ** 2))


def main(argv):
    only = set(argv[1:])
    os.makedirs(SFX_DIR, exist_ok=True)
    os.makedirs(AMB_DIR, exist_ok=True)
    rows = []
    for name, fn in ONE_SHOTS.items():
        if only and name not in only:
            continue
        x = fn()
        path = os.path.join(SFX_DIR, name + ".wav")
        write_wav(path, x)
        pk, rms = stats(x)
        rows.append((os.path.relpath(path, ROOT), len(x) / SR, os.path.getsize(path), pk, rms))
    for name, fn in AMBIENCE.items():
        if only and name not in only:
            continue
        st = make_loop(fn())
        path = os.path.join(AMB_DIR, name + ".ogg")
        write_ogg(path, st)
        pk, rms = stats(st)
        rows.append((os.path.relpath(path, ROOT), st.shape[1] / SR, os.path.getsize(path), pk, rms))
    print(f"{'file':40s} {'dur s':>7s} {'bytes':>9s} {'peak dB':>8s} {'rms dB':>8s}")
    for p, d, sz, pk, rms in rows:
        print(f"{p:40s} {d:7.3f} {sz:9d} {to_db(pk):8.1f} {to_db(rms):8.1f}")


if __name__ == "__main__":
    main(sys.argv)
