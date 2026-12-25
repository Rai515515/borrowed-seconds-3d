"""Borrowed Seconds sound effects and world sounds, modelled from how real things make noise (no samples, nothing to license).
usage: make_sounds.py <out folder for sfx .wav> <out folder for ambience .ogg> [only names starting with this]
metal = ringing modes, water = rising bubbles, air = noise whose colour moves, steps = heel + sole + what the ground adds.
LEVEL holds how loud each sound is in the game (one place for the whole mix). Several takes per sound: name_1, name_2, ..."""
import sys, os, subprocess, zlib
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve, istft, stft
SR = 44100
SFX, AMB = sys.argv[1], sys.argv[2]
ONLY = sys.argv[3] if len(sys.argv) > 3 else ""
rng = np.random.default_rng(1)
U = lambda a, b: float(rng.uniform(a, b))
LOG = lambda a, b: float(np.exp(rng.uniform(np.log(a), np.log(b))))

# ---------- tools ----------
def T(sec): return np.arange(int(sec * SR)) / SR
def filt(x, lo=None, hi=None, order=2):
    if lo and hi: s = butter(order, [lo, min(hi, SR * .48)], 'band', fs=SR, output='sos')
    elif lo: s = butter(order, lo, 'high', fs=SR, output='sos')
    else: s = butter(order, min(hi, SR * .48), 'low', fs=SR, output='sos')
    return sosfilt(s, x)
def noise(sec, lo=None, hi=None, order=2):
    x = rng.standard_normal(int(sec * SR) + 400)
    return (filt(x, lo, hi, order) if (lo or hi) else x)[400:]
def brown(sec, hi=400): x = np.cumsum(rng.standard_normal(int(sec * SR))); x = filt(x, 22); x = filt(x, None, hi); return x / (np.abs(x).max() + 1e-9)
class Take:
    """A strip of tape: put sounds on it at a time."""
    def __init__(s, sec): s.x = np.zeros(int(sec * SR))
    def put(s, at, y, vol=1.0):
        n = min(350, len(y) // 3); y = y.copy(); y[-n:] *= np.linspace(1, 0, n)        # no piece ends with a click
        a = max(int(at * SR), 0); e = min(a + len(y), len(s.x))
        if e > a: s.x[a:e] += y[:e - a] * vol
        return s
def modes(freqs, decays, amps, sec, hit=.0015, soft=0.0):
    """A thing that was struck: every mode rings and dies on its own. hit = contact time (long = dull)."""
    t = T(sec); y = np.zeros(len(t))
    for f, d, a in zip(freqs, decays, amps):
        if f < SR * .46: y += a * np.exp(-t * d) * np.sin(2 * np.pi * f * t + U(0, 6.28))
    n = max(int(hit * SR), 2); p = np.hanning(n + 2)[1:-1] * (1 + soft * rng.standard_normal(n))
    return fftconvolve(y, p / p.sum())[:len(t)]
def metal(f0, sec, n=14, spread=1.0, ring=1.0, bright=.75, hit=.0008):
    k = np.arange(1, n + 1); r = (k ** (1.28 * spread)) * (1 + rng.normal(0, .035, n)); f = f0 * r
    # real plates come in pairs of nearly equal modes: that is the shimmer
    f2 = f * (1 + rng.uniform(.002, .009, n)); d = (2.2 + (f / 900) ** .8 * 3.2) / ring; a = bright ** (k - 1) * rng.uniform(.45, 1, n)
    return modes(np.r_[f, f2], np.r_[d, d * 1.1], np.r_[a, a * .6], sec, hit)
def wood(f0, sec=.3, hit=.002):
    r = np.array([1, 1.72, 2.41, 3.3, 4.55, 5.9]) * (1 + rng.normal(0, .04, 6)); return modes(f0 * r, 28 + f0 * r * .035, [1, .7, .5, .35, .22, .14], sec, hit, .4)
def glass(f0, sec=.7):
    n = 9; r = np.sort(rng.uniform(1, 6.5, n)); r[0] = 1; return modes(f0 * r, 9 + f0 * r * .0016, rng.uniform(.2, 1, n) / np.sqrt(r), sec, .0004)
def thud(f, sec=.3, drop=.5, d=16):
    t = T(sec); w = 2 * np.pi * np.cumsum(f * (1 + drop * np.exp(-t * 40))) / SR       # overtones: a phone speaker cannot play the ground note
    return (np.sin(w) + .42 * np.sin(2 * w + .4) * np.exp(-t * d * .4) + .22 * np.sin(4 * w) * np.exp(-t * d)) * np.exp(-t * d) * np.minimum(t / .002, 1)
def burst(sec, lo, hi, d, a=.0006): t = T(sec); return noise(sec, lo, hi)[:len(t)] * np.exp(-t * d) * np.minimum(t / a, 1)
def air(sec, freq, width, amp, seedless=True):
    """Moving air: noise painted in time and pitch. freq, width (octaves), amp are functions of 0..1."""
    n = int(sec * SR); f, tt, Z = stft(rng.standard_normal(n + 2048), SR, nperseg=1024, noverlap=896); u = np.clip(tt * SR / n, 0, 1)
    lf = np.log2(np.maximum(f, 20))[:, None]; g = np.exp(-.5 * ((lf - np.log2(freq(u))[None]) / width(u)[None]) ** 2) * amp(u)[None]
    return istft(Z * g, SR, nperseg=1024, noverlap=896)[1][:n]
def drop(f=None, vol=1.0):
    """One bubble in water (Minnaert): it rings, and its pitch climbs as it reaches the surface."""
    f = f or LOG(700, 4200); d = .13 * f / 10 + .0072 * f ** 1.5 / 10; d = max(d, 18); t = T(min(6 / d, .25))
    return vol * np.sin(2 * np.pi * f * t * (1 + U(.0, .1) * d * t)) * np.exp(-d * t) * np.minimum(t / .0006, 1)
def splash(sec, count, size=1.0, lo=500, hi=3800):
    k = Take(sec + .1)
    for _ in range(count): k.put(rng.beta(1.2, 3.2) * sec, drop(LOG(lo, hi) / size, U(.2, 1)))
    b = burst(sec, 900, 7500, 9 / sec, .004); return k.x[:len(b)] * .5 + b * .22 + burst(sec, 200, 900, 14 / sec, .002)[:len(b)] * .5
def ratchet(times, f=2600, vol=None):
    k = Take(times[-1] + .15)
    for i, a in enumerate(times): v = .5 if vol is None else .5 * vol[i]; k.put(a, metal(f * U(.96, 1.05), .09, 7, .9, .35), v).put(a, burst(.03, 2500, 9000, 260), v)
    return k.x
def spring(f, sec, vol=1.0):
    """A coil spring let loose: high waves run ahead of low ones, again and again."""
    t = T(sec); y = np.zeros(len(t))
    for r in range(5):
        a = r * .055; u = np.maximum(t - a, 1e-4); on = t > a
        y += on * np.sin(2 * np.pi * (f * 5 * np.sqrt(u) * .22 + f * u)) * np.exp(-u * 13) * .62 ** r
    return y * vol
def space(x, sec=.35, wet=.16, dark=4200):
    """Early reflections of a street or a hall, so nothing sounds like it was made in a box."""
    n = int(sec * SR); ir = np.zeros(n)
    for _ in range(14): ir[int(LOG(.006, .07) * SR) % n] += rng.choice([-1, 1]) * U(.4, 1)
    ir += rng.standard_normal(n) * np.exp(-np.arange(n) / SR * 6.5 / sec) * .12
    ir = filt(ir, 160, dark, 1); ir /= np.sqrt((ir ** 2).sum()); return np.r_[x, np.zeros(n)] + wet * fftconvolve(np.r_[x, np.zeros(1)], ir)[:len(x) + n]
def dirt(x, k): m = np.abs(x).max() + 1e-9; return np.tanh(x / m * k) / np.tanh(k) * m
def trim(x):
    big = np.where(np.abs(x) > np.abs(x).max() * .0025)[0]; e = min(big[-1] + 300, len(x)); x = x[:e].copy(); n = min(500, e); x[-n:] *= np.linspace(1, 0, n); return x

# ---------- steps ----------
def step(ground, weight=1.0):
    k = Take(.42); w = weight; toe = U(.055, .085)
    k.put(0, thud(U(72, 96) / w ** .4, .16, .6, 34), .8 * w); k.put(0, burst(.05, 700, 3800, 120), .30); k.put(toe, burst(.06, 900, 4600, 85, .004), .17)
    k.put(.012, air(.10, lambda u: 2300 + 900 * u, lambda u: .7 + 0 * u, lambda u: np.sin(np.pi * u) ** 2), .9)
    if ground == 'wet':
        k.put(0, burst(.09, 1800, 9000, 48, .003), .42)
        for _ in range(int(U(7, 15))): k.put(rng.beta(1.3, 3) * .22, drop(LOG(1100, 5200)), U(.05, .22))
        k.put(toe + .03, burst(.10, 2500, 9500, 40, .012), .16)
    elif ground == 'water':
        k.put(0, splash(.34, 46, 1.25), 1.2); k.put(toe, splash(.25, 24, 1.0), .6)
    elif ground == 'wood':
        k.put(0, wood(U(118, 150), .25, .003), .85); k.put(toe, wood(U(190, 240), .18, .002), .34)
        if rng.random() < .3: k.put(.05, creak(.22, U(260, 420)), .05)
    elif ground == 'metal':
        k.put(0, metal(U(150, 200), .4, 12, .85, .55, .8, .002), .30); k.put(toe, metal(U(240, 330), .3, 9, .9, .4, .7, .0015), .12)
    else:                                                                     # stone
        k.put(0, burst(.02, 2000, 8000, 330), .55); k.put(toe, burst(.02, 2600, 9000, 300), .24)
    return space(k.x, .3 if ground != 'stone' else .7, .10 if ground != 'stone' else .2)
def step_mech(big=False):
    k = Take(.6); s = 1.7 if big else 1.0
    k.put(0, thud(62 / s ** .4, .3, .8, 20 / s), 1.0 * s); k.put(0, metal(U(170, 215) / s, .5, 13, .9, .5, .8, .0018), .32); k.put(0, burst(.05, 500, 3500, 90), .4)
    k.put(U(.07, .10), metal(U(900, 1300) / s, .2, 7, 1, .3), .10); k.put(U(.02, .05), burst(.09, 3000, 9000, 50, .02), .07 * s)     # joint, piston
    return space(k.x, .4, .14)
def creak(sec, f):
    """Stick and slip: a rope, a hinge, a plank."""
    n = int(sec * SR); rate = f * .22 * (1 + .5 * np.sin(np.linspace(0, U(3, 8), n))) + rng.normal(0, 1, n); ph = np.cumsum(rate) / SR; p = np.diff(np.floor(ph), prepend=0) * rng.uniform(.4, 1, n)
    y = fftconvolve(p, modes(f * np.array([1, 1.9, 2.7, 4.1, 5.8]), [70, 90, 120, 160, 200], [1, .8, .6, .4, .3], .08))[:n]
    return y / (np.abs(y).max() + 1e-9) * np.hanning(n) ** .6

# ---------- fighting ----------
def whoosh(sec, lo, top, end, peak=.45, sharp=5.0, ring=0.0):
    f = lambda u: np.where(u < peak, lo * (top / lo) ** (u / peak), top * (end / top) ** ((u - peak) / (1 - peak)))
    a = lambda u: np.exp(-((u - peak) * sharp) ** 2) * np.where(u < peak, 1, .85)
    y = air(sec, f, lambda u: .62 + 0 * u, a) + air(sec, lambda u: f(u) * 2.6, lambda u: .5 + 0 * u, lambda u: a(u) ** 1.6) * .35
    if ring:                                                                  # the edge sings as it cuts the air
        t = T(sec); u = t / sec; w = f(u) * 1.25 * (1 + .02 * filt(rng.standard_normal(len(t)), None, 40)); y = y + ring * np.sin(2 * np.pi * np.cumsum(w) / SR) * a(u) ** 2 * np.std(y) * 2
    return y
def swing(): return whoosh(U(.22, .27), 420, U(1900, 2600), 700, U(.42, .5), 5.2, .22)
def swing_heavy(): return whoosh(.42, 190, U(1000, 1300), 260, .5, 4.4, .16) + np.r_[whoosh(.36, 90, 420, 120, .5, 4), np.zeros(int(.42 * SR) - int(.36 * SR))] * .8
def swing_fist(): return whoosh(U(.24, .28), 160, U(620, 820), 220, .5, 4.6)
def bits(k, at, sec, count, lo, hi, vol):
    """Small parts that fly off and land."""
    for _ in range(count): k.put(at + rng.beta(1.1, 2.4) * sec, metal(LOG(lo, hi), .16, 6, 1.0, .35, .7, .0004), vol * U(.2, 1))
def hit():
    k = Take(.6); k.put(0, burst(.03, 1500, 12000, 190, .0002), 1.0); k.put(0, metal(U(520, 760), .5, 15, .95, .55, .84, .0004), .62)
    k.put(.001, thud(U(125, 155), .16, .9, 30), 1.0); k.put(.004, dirt(burst(.09, 350, 2600, 46), 3), .55); bits(k, .03, .22, 7, 1800, 5200, .16); return space(dirt(k.x, 1.5), .35, .16)
def heavy():
    k = Take(1.0); k.put(0, burst(.04, 900, 11000, 120, .0002), 1.0); k.put(0, metal(U(230, 300), .95, 17, .95, .8, .86, .0007), .75); k.put(0, thud(74, .42, 1.2, 11), 1.6)
    k.put(.006, dirt(burst(.2, 180, 1900, 24), 4), .85); bits(k, .05, .4, 13, 1300, 4600, .2); return space(dirt(k.x, 1.9), .5, .2)
def hit_fist():
    k = Take(.6); k.put(0, thud(U(88, 104), .3, 1.1, 17), 1.5); k.put(0, metal(U(300, 380), .5, 12, .9, .45, .74, .0016), .6); k.put(0, dirt(burst(.07, 250, 2200, 60), 3), .8); bits(k, .03, .2, 5, 1500, 4000, .13); return space(dirt(k.x, 1.7), .35, .16)
def hurt():
    k = Take(.5); k.put(0, thud(U(105, 125), .2, .8, 26), 1.3); k.put(0, burst(.05, 300, 2400, 85), .8); k.put(.004, air(.16, lambda u: 1500 - 500 * u, lambda u: .8 + 0 * u, lambda u: np.exp(-u * 4)), .8)
    k.put(.0, metal(U(820, 980), .16, 6, 1, .25), .16); return space(k.x, .3, .12)
def block():
    k = Take(1.2); f = U(640, 820); k.put(0, burst(.02, 3000, 14000, 260, .0002), .9); k.put(0, metal(f, 1.1, 16, .92, 1.25, .88, .0003), .8); k.put(0, thud(150, .14, .6, 34), .7)
    k.put(.012, air(.22, lambda u: 5200 - 2500 * u, lambda u: .5 + 0 * u, lambda u: np.exp(-u * 5)), .25); return space(k.x, .5, .2)
def kill():
    k = Take(1.7); k.put(0, heavy()[:int(.9 * SR)], .75); k.put(.10, spring(U(260, 340), .7), .20); k.put(.24, spring(U(480, 620), .5), .11)
    for i in range(5): k.put(.22 + .13 * i * U(.8, 1.3), metal(U(330, 900), .5, 11, .95, .5, .8, .0009), .30 * .82 ** i); k.put(.22 + .13 * i, thud(U(90, 150), .12, .5, 36), .4 * .8 ** i)
    bits(k, .2, 1.1, 22, 1500, 6000, .15); return space(k.x, .5, .2)
def dodge():
    k = Take(.5); k.put(0, whoosh(.34, 260, 1100, 380, .36, 4.0), 1.0)
    for i in range(6): k.put(.04 + i * U(.026, .036), burst(.045, 500, 3200, 70, .006), .22 * U(.5, 1))      # the coat
    return k.x
def jump():
    k = Take(.4); k.put(0, burst(.06, 600, 3500, 70, .003), .5); k.put(0, thud(90, .1, .5, 45), .5); k.put(.02, whoosh(.24, 380, 1300, 700, .4, 4.2), .5); return k.x
def land(): k = Take(.5); k.put(0, step('wet', 1.5), 1.2); k.put(.03, step('wet', 1.1), .7); k.put(.02, whoosh(.2, 700, 900, 300, .2, 4), .3); return k.x
def shot():
    k = Take(1.1); k.put(0, rng.standard_normal(int(.004 * SR)) * np.linspace(1, 0, int(.004 * SR)), 1.4); k.put(0, dirt(burst(.16, 250, 9000, 42, .0001), 4), 1.0); k.put(0, thud(U(105, 120), .16, 2.2, 26), 1.3)
    k.put(0, metal(U(1500, 1750), .3, 8, 1, .5), .18); k.put(.055, metal(2300, .08, 6, .9, .3), .16); k.put(.02, air(.7, lambda u: 1900 * np.exp(-u * 1.6), lambda u: 1.1 + 0 * u, lambda u: np.exp(-u * 6)), .30); return space(dirt(k.x, 1.6), .7, .3)
def reload():
    k = Take(.7); k.put(0, metal(1500, .1, 7, .9, .3), .6); k.put(0, burst(.02, 2000, 9000, 240), .5); k.put(.10, ratchet(.02 + np.cumsum(rng.uniform(.026, .034, 8)), 3000), .35); k.put(.42, metal(980, .16, 9, .9, .35), .8); k.put(.42, burst(.03, 1500, 8000, 170), .7); return space(k.x, .25, .1)
def lock(): return space(ratchet([0, .045], 3400, [.7, 1.0]), .2, .08)
def tele():
    n = 9; t = np.cumsum(np.linspace(.042, .020, n)); k = Take(.55); k.put(0, ratchet(t, 2100, np.linspace(.35, 1, n)), 1.0)     # a spring being wound: get ready
    k.put(.05, air(.36, lambda u: 500 * 5 ** u, lambda u: .4 + 0 * u, lambda u: u ** 2 * (u < .97)), 1.1); k.put(.34, metal(1250, .2, 8, .9, .6), .30); return space(k.x, .25, .1)
def tele_heavy():
    n = 11; t = np.cumsum(np.linspace(.075, .036, n)); k = Take(1.1); k.put(0, ratchet(t, 780, np.linspace(.4, 1, n)), 1.2); u = T(.75); w = 48 + 60 * (u / .75) ** 2
    k.put(0, dirt(np.sin(2 * np.pi * np.cumsum(w) / SR) * (u / .75) ** 1.4 * np.clip((.75 - u) / .05, 0, 1), 3), 1.1); k.put(.1, creak(.6, 150), .40); k.put(.62, metal(420, .5, 12, .9, .6), .45); return space(k.x, .5, .2)
def orb():
    t = T(.62); u = t / .62; f = 190 * 3.4 ** u; ph = 2 * np.pi * np.cumsum(f) / SR; y = np.sin(ph) + .5 * np.sin(2.01 * ph) + .35 * np.sin(3.02 * ph)
    y *= u ** 1.5 * (.7 + .3 * np.sign(np.sin(2 * np.pi * np.cumsum(28 + 40 * u) / SR))) * np.clip((1 - u) / .06, 0, 1); k = Take(.8); k.put(0, y, .4)
    for _ in range(26): k.put(U(0, .58) ** .8, burst(.012, 2500, 12000, 420, .0002), U(.1, .5))
    return space(k.x, .3, .12)
def roar():
    """A great machine that is angry: brass throat, loose plates, breath."""
    t = T(1.7); u = t / 1.7; f = 58 * (1 + .55 * np.sin(np.pi * np.minimum(u * 1.25, 1)) ** 1.3) * (1 + .012 * filt(rng.standard_normal(len(t)), None, 25) * 6)
    ph = np.cumsum(f) / SR; y = sum(np.sin(2 * np.pi * ph * h) / h ** .75 for h in range(1, 26)); y *= .75 + .25 * np.sin(2 * np.pi * 23 * t + 2 * np.sin(5 * t))
    y = sum(filt(y, a, b) * g for a, b, g in [(70, 260, 1), (380, 640, 1.3), (900, 1300, .8), (2200, 3000, .3)]); e = np.minimum(t / .09, 1) * np.clip((1 - u) / .45, 0, 1) ** 1.4
    k = Take(2.1); k.put(0, dirt(y * e, 3), 1.0); k.put(0, noise(1.7, 300, 2400)[:len(t)] * e * np.std(y), .45); k.put(.02, metal(180, 1.2, 14, .9, .7), .35 * np.abs(y).max()); return space(k.x, .9, .3)
def slam():
    k = Take(1.7); k.put(0, thud(46, .9, 1.5, 6.5), 2.0); k.put(0, dirt(burst(.35, 90, 1500, 13), 4), 1.2); k.put(0, burst(.04, 1200, 9000, 110), .7); k.put(0, metal(150, 1.1, 13, .9, .7, .8, .002), .42)
    for _ in range(26): k.put(.06 + rng.beta(1.2, 3) * 1.1, burst(.03, 500, 4500, 150), U(.04, .22))                      # stones come down
    return space(dirt(k.x, 1.6), .8, .28)
def boom():
    k = Take(2.4); t = T(1.8); k.put(0, dirt(brown(1.8, 900) * np.exp(-t * 3.6) * np.minimum(t / .003, 1), 3), 1.5); k.put(0, thud(40, 1.2, 2.4, 4.5), 1.6); k.put(0, burst(.09, 400, 11000, 45, .0002), 1.1)
    k.put(.02, air(1.5, lambda u: 2600 * np.exp(-u * 2.8) + 90, lambda u: 1.2 + 0 * u, lambda u: np.exp(-u * 4.5)), .9); bits(k, .15, 1.4, 26, 900, 5000, .10); return space(dirt(k.x, 1.8), 1.0, .3)
# ---------- things ----------
def crash():
    k = Take(1.4); k.put(0, thud(95, .25, .8, 20), 1.1); k.put(0, burst(.05, 600, 9000, 85, .0002), .9); k.put(0, metal(340, .7, 13, .95, .5), .35)
    for _ in range(7): k.put(rng.beta(1.1, 3) * .5, wood(U(170, 520), .22, .0012), U(.2, .7))
    for _ in range(30): k.put(.01 + rng.beta(1.1, 3) * .95, glass(LOG(1900, 7000), .28), U(.03, .20))
    return space(k.x, .45, .18)
def gate(up):
    k = Take(1.5); sec = .82
    for a in np.arange(.0, sec, .028): k.put(a * U(.985, 1.015), metal(U(300, 420), .10, 8, .9, .22, .8, .001), .34 * U(.5, 1)); k.put(a, burst(.02, 900, 6000, 210), .20 * U(.4, 1))      # slats over the roller
    k.put(0, noise(sec, 120, 700)[:int(sec * SR)] * np.hanning(int(sec * SR)) ** .4, .16); k.put(0, metal(520, .2, 9, .9, .4), .5)
    if up: k.put(sec, metal(260, .5, 12, .9, .5), .5); k.put(sec, thud(100, .2, .5, 26), .6)
    else: k.put(sec, metal(150, .8, 15, .9, .8, .85, .002), 1.0); k.put(sec, thud(58, .5, .9, 11), 1.7); k.put(sec, burst(.06, 500, 6000, 70), .8)
    return space(k.x, .8, .24)
def coins():
    k = Take(.55)
    for i in range(int(U(3, 5))): k.put(i * U(.03, .055), metal(U(2300, 3300), .34, 7, .82, .9, .62, .0003), U(.4, 1)); k.put(i * .04, burst(.008, 4000, 13000, 500), .2)
    return space(k.x, .25, .1)
def heal():
    k = Take(1.5); k.put(0, air(.7, lambda u: 700 + 1500 * u, lambda u: .6 + 0 * u, lambda u: np.sin(np.pi * u) ** 1.5), .5)
    for i, f in enumerate([523, 784, 1047]): k.put(.10 + i * .085, modes([f, f * 2.01, f * 3.02], [4, 6, 9], [1, .3, .12], 1.1, .004), .22)
    k.put(0, ratchet(np.arange(6) * .08, 3300, [.3, .4, .5, .6, .7, .8]), .25); return space(k.x, .9, .28)
def buy(): k = Take(1.2); k.put(0, metal(620, .15, 8, .9, .3), .6); k.put(.05, burst(.05, 900, 5000, 90), .5); k.put(.13, metal(2100, .9, 6, .72, 2.2, .55, .0004), .55); k.put(.17, coins(), .5); return space(k.x, .3, .12)
def nope(): k = Take(.4); [k.put(a, wood(150, .16, .004), .8) for a in (0, .11)]; [k.put(a, metal(400, .1, 6, .9, .2), .2) for a in (0, .11)]; return space(k.x, .2, .08)
def stamp(): k = Take(.6); k.put(0, thud(82, .22, 1.0, 22), 1.4); k.put(0, wood(210, .2, .0015), .7); k.put(0, burst(.035, 700, 5000, 110), .8); k.put(.07, ratchet([0], 1700), .16); return space(k.x, .3, .12)
def click(): k = Take(.09); k.put(0, burst(.012, 2200, 9000, 420, .0002), .8); k.put(0, metal(2700, .07, 5, .9, .22), .35); k.put(.001, wood(620, .05, .0008), .4); return k.x
def tempo(up):
    k = Take(.8); fs = [587, 880, 1175] if up else [440, 330, 247]
    for i, f in enumerate(fs): k.put(i * .055, modes([f, f * 2.76, f * 5.4], [7, 13, 22], [1, .32, .12], .6, .0012), .5)
    k.put(0, whoosh(.3, 400, 2600, 1800, .6, 4) if up else whoosh(.32, 1200, 1300, 260, .25, 3.6), .35); return space(k.x, .4, .16)
def win():
    k = Take(3.4)
    for a, f, v in [(0, 196, 1), (.0, 293.7, .7), (.34, 392, .8), (.68, 587.3, .8)]: k.put(a, modes(f * np.array([.5, 1, 1.19, 1.5, 2, 2.6, 3.4]), np.array([.9, 1.3, 1.8, 2.3, 2.8, 4, 6]), [.5, 1, .5, .4, .5, .25, .15], 2.6, .0025), v * .4)
    k.put(0, burst(.02, 1500, 7000, 250), .25); return space(k.x, 1.4, .35)
def fall():
    k = Take(2.6); t = 0.0; gap = .07                                                                                       # his clock runs down
    for i in range(13): k.put(t, metal(2400 * .965 ** i, .09, 6, .9, .3), .6 * .95 ** i); t += gap; gap *= 1.17
    u = T(2.2); k.put(0, np.sin(2 * np.pi * np.cumsum(150 * np.exp(-u * 1.1) + 30) / SR) * np.exp(-u * 1.5) * np.minimum(u / .05, 1), .9); k.put(.05, thud(60, .5, .6, 9), 1.0); return space(k.x, 1.2, .35)
def perfect():
    k = Take(1.7); r = whoosh(.42, 300, 3200, 3300, .93, 3.2); k.put(0, r, .55); k.put(.38, thud(52, .7, 1.0, 6), 1.1)                 # air is sucked in, then the world holds its breath
    k.put(.38, modes(np.array([880, 1318.5, 1760, 2637, 4186]), [2.4, 3, 4, 6, 9], [1, .6, .5, .25, .12], 1.2, .003), .42); return space(k.x, 1.3, .4)
def blink():
    k = Take(.9); k.put(0, whoosh(.30, 260, 4200, 4400, .95, 3), .7); k.put(.28, whoosh(.36, 3600, 3600, 180, .05, 2.6), .8); k.put(.28, thud(66, .3, 1.6, 14), .9); k.put(.27, ratchet(np.arange(5) * .02, 3600, [1, .8, .6, .4, .3]), .4); return space(k.x, .7, .3)
def wipe(): return whoosh(.5, 240, 1500, 420, .45, 3.8)
def rush(): k = Take(.9); k.put(0, splash(.8, 120, 1.6, 350, 2600), 1.0); k.put(0, whoosh(.8, 220, 700, 260, .3, 2.6), .7); return space(k.x, .6, .22)
def bell_big():
    f = 98; r = np.array([.5, 1, 1.2, 1.5, 2, 2.51, 2.66, 3.01, 4.02, 5.3, 6.7]); k = Take(6.5)
    k.put(0, modes(f * r, np.array([.35, .5, .62, .8, .95, 1.3, 1.5, 1.8, 2.6, 4, 6]), [.7, 1, .75, .5, .7, .3, .3, .25, .2, .12, .08], 6.2, .005), .5); k.put(0, metal(900, .3, 9, .9, .4), .12); return space(k.x, 2.4, .5, 2500)
# ---------- only in scenes ----------
def static(sec, env=None):
    n = int(sec * SR); x = noise(sec, 500, 3600)[:n]; g = np.repeat(rng.uniform(.25, 1, n // 900 + 1), 900)[:n]; y = x * filt(g, None, 60)
    for _ in range(int(sec * 30)): a = rng.integers(0, max(n - 200, 1)); y[a:a + 120] += rng.standard_normal(min(120, n - a)) * U(1, 3)
    return filt(y, 420, 3400) * (np.ones(n) if env is None else env(np.linspace(0, 1, n)))
def radio(): k = Take(.3); k.put(0, burst(.012, 900, 4000, 380), 1.0); k.put(.012, static(.16, lambda u: np.exp(-u * 3)), .45); return k.x
def radio_lost(): k = Take(1.6); k.put(0, static(1.3, lambda u: np.minimum(u * 9, 1) * (1 - u) ** .7), .8); k.put(1.28, burst(.015, 800, 3500, 320), 1.0); return k.x
def line_dead(): k = Take(.9); k.put(0, burst(.02, 500, 3000, 260), 1.2); k.put(.02, metal(520, .1, 6, .9, .2), .5); t = T(.6); k.put(.10, np.sin(2 * np.pi * 425 * t) * np.clip((.6 - t) / .02, 0, 1) * np.minimum(t / .01, 1), .10); return k.x
def bowl(): k = Take(.9); k.put(0, wood(170, .25, .003), .7); k.put(0, modes(np.array([1180, 2540, 3910, 5230]), [16, 24, 34, 46], [1, .6, .35, .2], .5, .0007), .5); k.put(.07, modes(np.array([1180, 2540, 3910]), [16, 24, 34], [1, .6, .35], .4, .0007), .2); k.put(.03, splash(.2, 8, 1.3), .12); return space(k.x, .3, .1)
def give():
    k = Take(3.0)                                                                                                             # two clocks, not together at first, then together
    for i in range(6): a = .1 + i * .42; k.put(a, metal(2500, .08, 6, .9, .3), .7); k.put(a + .13 * max(1 - i / 3, 0), metal(1900, .08, 6, .9, .3), .6)
    for i, f in enumerate([392, 587.3, 784]): k.put(1.5 + i * .1, modes([f, f * 2, f * 3], [1.8, 3, 5], [1, .25, .1], 1.4, .006), .16)
    return space(k.x, 1.0, .3)
def mask_off():
    k = Take(4.6); k.put(0, metal(1350, .16, 8, .9, .35), .8); k.put(0, burst(.02, 1500, 8000, 220), .7); k.put(.18, metal(1100, .16, 8, .9, .35), .7); k.put(.34, creak(.62, 330), .55); k.put(.30, air(.7, lambda u: 3200 - 1500 * u, lambda u: .7 + 0 * u, lambda u: np.exp(-u * 4)), .35)
    a, v, g = 1.55, 1.0, .42                                                                                                    # it falls, and will not lie still
    for i in range(9): k.put(a, metal(430 * U(.97, 1.03), 1.6 if i < 3 else .6, 16, .92, 1.2 if i < 3 else .7, .86, .0008), .85 * v); k.put(a, thud(120, .15, .5, 34), .8 * v); a += g; g *= .74; v *= .70
    return space(k.x, 1.8, .4)
def vault():
    k = Take(4.2); k.put(0, metal(300, .5, 12, .9, .5), .7); k.put(.25, ratchet(np.cumsum(np.full(9, .085)), 700), .7); k.put(1.1, metal(130, 1.4, 16, .9, .9, .85, .003), 1.0); k.put(1.1, thud(50, .7, .8, 8), 1.6)
    k.put(1.35, creak(1.7, 95), .7); k.put(1.35, brown(2.0, 180) * np.hanning(int(2.0 * SR)), .6); k.put(1.3, air(1.8, lambda u: 900 - 300 * u, lambda u: .9 + 0 * u, lambda u: np.exp(-u * 3)), .5); return space(k.x, 1.7, .4)
def key_glow():
    k = Take(2.6); t = T(2.2); u = t / 2.2; y = sum(np.sin(2 * np.pi * f * t + 2 * np.sin(2 * np.pi * U(3, 6) * t)) * a for f, a in [(440, .5), (659.3, .4), (880, .35), (1318.5, .2), (2637, .08)]); k.put(0, y * np.sin(np.pi * u) ** 1.4, .30)
    k.put(0, air(2.2, lambda u: 2400 + 2600 * u, lambda u: .35 + 0 * u, lambda u: np.sin(np.pi * u) ** 2), .35); return space(k.x, 1.2, .35)
def tear():
    k = Take(1.4)
    for i in range(8): k.put(i * U(.055, .085), burst(.05, 700, 9000, 60, .0004), U(.4, 1)); k.put(i * .07, metal(U(600, 1500), .3, 9, 1, .5), U(.1, .35))
    k.put(.1, static(.7, lambda u: np.exp(-u * 3)), .5); return space(k.x, .6, .2)
def power_down():
    t = T(3.6); u = t / 3.6; f = 220 * np.exp(-u * 2.6) + 18; ph = 2 * np.pi * np.cumsum(f) / SR; y = sum(np.sin(h * ph) / h for h in (1, 2, 3, 5, 7)) * np.exp(-u * 2.0) * np.minimum(t / .02, 1); k = Take(4.6); k.put(0, y, .5)
    a, g = .1, .11
    for i in range(14): k.put(a, metal(300 * .97 ** i, .4, 11, .9, .5), .5 * .93 ** i); k.put(a, thud(90, .1, .4, 40), .5); a += g; g *= 1.17
    return space(k.x, 1.8, .38)
def crowd_up():
    k = Take(4.0)
    for i in range(95): a = U(0, 3.3); k.put(a, step('stone', U(.7, 1.2))[:int(.3 * SR)], .25 * (.35 + a / 3.3))
    k.put(0, walla(3.8, 10) * np.linspace(.2, 1, int(3.8 * SR)), .8); return space(k.x, 1.6, .45, 2600)
def kite():
    k = Take(2.4)
    for i in range(22): k.put(.1 + i * .085 * U(.8, 1.2), burst(.07, 400, 2600, 50, .008), U(.2, .8))
    k.put(0, air(2.2, lambda u: 520 + 200 * np.sin(9 * u), lambda u: .8 + 0 * u, lambda u: np.sin(np.pi * u)), .8); return space(k.x, .8, .25)
# ---------- people far away ----------
VOWELS = [(730, 1090, 2440), (530, 1840, 2480), (270, 2290, 3010), (570, 840, 2410), (300, 870, 2240), (640, 1190, 2390), (490, 1350, 1690)]
def walla(sec, people):
    """Nobody can be understood: many throats, each with its own pitch, vowels and pauses."""
    n = int(sec * SR); out = np.zeros(n)
    for _ in range(people):
        f0 = U(95, 150) if rng.random() < .55 else U(170, 245); a = int(U(0, .3) * SR); y = np.zeros(n + SR)
        while a < n:
            for _s in range(int(U(3, 11))):
                m = int(U(.09, .24) * SR); t = np.arange(m) / SR; f = f0 * (1 + U(-.12, .16) + U(-.15, .1) * t / t[-1]); ph = np.cumsum(f * np.ones(m)) / SR; src = np.diff(np.floor(ph), prepend=0) + .02 * rng.standard_normal(m)
                v = VOWELS[rng.integers(0, 7)]; s = sum(filt(src, fr * .9, fr * 1.1, 1) * g for fr, g in zip(v, (1, .55, .25))) * np.hanning(m) ** .5
                if a + m > n: break
                y[a:a + m] += s
                if rng.random() < .35: q = burst(.05, 2500, 7000, 60, .01); y[a:a + len(q)] += q * .012
                a += m + int(U(.0, .05) * SR)
            a += int(U(.25, 1.8) * SR)
        out += y[:n] * U(.4, 1)
    return filt(out, 180, 2300, 1) / (np.std(out) + 1e-9) * .2

# ---------- places: loops without a seam (everything wraps round) ----------
class Loop:
    def __init__(s, sec): s.sec = sec; s.n = int(sec * SR); s.x = np.zeros((2, s.n))
    def put(s, at, y, vol=1.0, pan=0.0):
        n = min(350, len(y) // 3); y = y.copy(); y[-n:] *= np.linspace(1, 0, n); i = (int(at * SR) + np.arange(len(y))) % s.n; l, r = np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4); np.add.at(s.x[0], i, y * vol * l); np.add.at(s.x[1], i, y * vol * r); return s
    def bed(s, make, vol=1.0, both=True):
        """A long noise, its end folded over its start."""
        f = SR
        for c in range(2):
            y = make(s.sec + 1.0)[:s.n + f]
            y = y / (np.std(y) + 1e-9); w = np.sin(np.linspace(0, np.pi / 2, f)); y[:f] = y[:f] * w + y[s.n:s.n + f] * w[::-1]; s.x[c] += y[:s.n] * vol * .1
        return s
    def slow(s, k, depth): u = np.arange(s.n) / s.n; return 1 - depth + depth * (.5 + .5 * np.sin(2 * np.pi * (k * u + rng.random())))
    def far(s, sec=1.6, wet=.4, dark=2600):
        n = int(sec * SR); y = s.x.copy()
        for c in range(2):
            ir = filt(rng.standard_normal(n), 120, dark, 1) * np.exp(-np.arange(n) / SR * 6 / sec); ir /= np.sqrt((ir ** 2).sum()); w = fftconvolve(s.x[c], ir); e = np.zeros(s.n)
            for i in range(0, len(w), s.n): q = w[i:i + s.n]; e[:len(q)] += q
            y[c] += wet * e
        s.x = y; return s
def rain(L, heavy=1.0, roof=0.0, vol=1.0):
    L.bed(lambda q: noise(q, 900, 9500, 1), .24 * heavy * vol); L.bed(lambda q: noise(q, 250, 1100, 1), .12 * heavy * vol)
    for _ in range(int(150 * heavy * L.sec)): L.put(U(0, L.sec), burst(.008, 2000, 11000, 600, .0002), LOG(.004, .05) * vol, U(-1, 1))
    for _ in range(int(34 * heavy * L.sec)): L.put(U(0, L.sec), drop(LOG(1200, 5000)), LOG(.004, .035) * vol, U(-1, 1))
    for _ in range(int(20 * roof * L.sec)): L.put(U(0, L.sec), metal(LOG(500, 1500), .09, 6, .9, .2), LOG(.01, .06) * vol, U(-.8, .8))
    return L
def wind(L, f=420, vol=1.0):
    n = L.n + SR; c = np.linspace(0, 1, n)
    def make(q): a, b = rng.random(2) * 6.28; return air(q, lambda u: f * 2 ** (.8 * np.sin(2 * np.pi * 3 * u + a) * .7 + .4 * np.sin(2 * np.pi * 7 * u + b)), lambda u: .55 + 0 * u, lambda u: .55 + .45 * np.sin(2 * np.pi * 4 * u + b))
    return L.bed(make, vol)
def sea(L, vol=1.0):
    for k in range(int(L.sec / 4)):
        at = k * L.sec / int(L.sec / 4) + U(-.4, .4); s = U(3.2, 4.4); p = U(-.6, .6)
        L.put(at, air(s, lambda u: 260 + 900 * np.sin(np.pi * u) ** 2, lambda u: 1.1 + 0 * u, lambda u: np.sin(np.pi * u ** .7) ** 2), 1.1 * vol, p); L.put(at + s * .42, air(1.9, lambda u: 5200 - 2600 * u, lambda u: .8 + 0 * u, lambda u: np.exp(-u * 3) * np.minimum(u * 12, 1)), .30 * vol, -p)
        for _ in range(60): L.put(at + s * .4 + rng.beta(1.2, 2.5) * 1.8, drop(LOG(400, 2200)), LOG(.01, .06) * vol, U(-1, 1))
    return L.bed(lambda q: brown(q, 260), .5 * vol)
def machines(L, vol=1.0):
    beat = L.sec / round(L.sec / .75)
    for i in range(round(L.sec / beat)):
        L.put(i * beat, thud(58, .3, .8, 16), .55 * vol, -.3); L.put(i * beat, metal(210, .3, 10, .9, .35, .75, .002), .16 * vol, -.3); L.put((i + .5) * beat, metal(430, .2, 9, .9, .3), .09 * vol, .4); L.put((i + .55) * beat, burst(.22, 2500, 9000, 16, .02), .05 * vol, .4)
        for j in range(4): L.put((i + j / 4) * beat, metal(1500, .05, 5, .9, .2), .04 * vol, .1)
    t = np.arange(L.n) / SR; hum = sum(np.sin(2 * np.pi * round(f * L.sec) / L.sec * t) / k for k, f in enumerate([50, 100, 150, 200, 301], 1)); L.x += hum * .035 * vol; return L.bed(lambda q: noise(q, 90, 600, 1), .18 * vol)
def clocks(L, count, vol=1.0):
    for _ in range(count):
        n = round(L.sec / LOG(.3, 1.1)); f = LOG(1100, 3600); p = U(-1, 1); v = LOG(.006, .05) * vol; o = U(0, 1)
        for i in range(n): L.put(o + i * L.sec / n, metal(f * (1 if i % 2 else .86), .06, 5, .9, .22), v, p)
    return L
def places():
    P = {}
    def new(name, sec=24): P[name] = Loop(sec); return P[name]
    want = lambda n: ("amb_" + n).startswith(ONLY)
    if want("market"):
        L = new("market"); rain(L, .8, .35); L.put(0, walla(23.5, 14), .16, -.4); L.put(7, walla(23.5, 12), .14, .5); L.far(1.4, .35); t = np.arange(L.n) / SR; b = np.sign(np.sin(2 * np.pi * 100 * t)) * (rng.random(L.n // 4410 + 1).repeat(4410)[:L.n] > .25); L.x[1] += filt(b, 700, 5000, 1) * .006       # a tired neon sign
        for _ in range(4): L.put(U(0, 24), bowl(), .05, U(-.7, .7))
    if want("roofs"): L = new("roofs"); rain(L, .55, 1.0); wind(L, 380, .9); L.far(1.0, .2)
    if want("depot"): L = new("depot"); rain(L, .7, .6); t = np.arange(L.n) / SR; L.x += sum(np.sin(2 * np.pi * f * t) * a for f, a in [(50, .03), (100, .03), (200, .012), (400, .005)]); [L.put(U(0, 24), metal(U(120, 260), 1.6, 13, .9, 1), .05, U(-.8, .8)) for _ in range(4)]; L.far(2.2, .5)
    if want("tide"): L = new("tide"); sea(L); [L.put(U(0, 24), creak(U(.5, 1.1), U(140, 260)), .05, U(-.8, .8)) for _ in range(6)]; [L.put(a, modes([660, 1640, 2900], [1.6, 3, 5], [1, .4, .2], 2.4, .002), .035, .7) for a in (3.1, 6.0, 14.2, 19.5)]; L.put(2, walla(22, 7), .06, -.6); L.far(1.4, .3)
    if want("ferry"):
        L = new("ferry"); n = round(24 * 5.5)
        for i in range(n): L.put(i * 24 / n, thud(U(52, 56), .16, .5, 24), .42, 0); L.put(i * 24 / n, burst(.05, 200, 1200, 60), .10, 0)
        L.bed(lambda q: brown(q, 300), .5); L.bed(lambda q: noise(q, 600, 5000, 1), .16); [L.put(U(0, 24), splash(.9, 60, 1.5), .10, U(-1, 1)) for _ in range(9)]; wind(L, 500, .35); [L.put(U(0, 24), creak(.9, 120), .06, U(-.5, .5)) for _ in range(5)]
    if want("bank"): L = new("bank"); L.bed(lambda q: brown(q, 170), .8); [L.put(U(0, 24), drop(LOG(500, 1700)), LOG(.04, .25), U(-1, 1)) for _ in range(46)]; [L.put(U(0, 24), creak(2.0, U(45, 80)), .10, U(-.6, .6)) for _ in range(3)]; [L.put(U(0, 24), splash(1.0, 40, 2), .05, U(-1, 1)) for _ in range(6)]; L.far(3.0, .8, 2200)
    if want("row"): L = new("row"); wind(L, 330, .45); clocks(L, 13, 1.7); L.put(1, walla(22, 6), .06, .5); L.put(9.5, modes([523, 1046, 1569], [1.4, 2.4, 4], [1, .4, .2], 2.6, .002), .04, -.6); L.put(10.3, modes([392, 784, 1176], [1.4, 2.4, 4], [1, .4, .2], 2.6, .002), .04, -.6); L.far(1.5, .35)
    if want("archive"): L = new("archive"); L.bed(lambda q: noise(q, 80, 420, 1), .28); clocks(L, 5, .8); [L.put(U(0, 24), wood(U(120, 200), .3, .004), .05, U(-.8, .8)) for _ in range(5)]; [L.put(U(0, 24), burst(.25, 1500, 7000, 14, .05), .014, U(-.8, .8)) for _ in range(5)]; L.far(2.6, .6)
    if want("works"): L = new("works"); machines(L, .75); [L.put(U(0, 24), burst(.8, 2500, 9000, 5, .06), .05, U(-.9, .9)) for _ in range(4)]; L.far(1.8, .4)
    if want("tower"):
        L = new("tower"); wind(L, 210, .7); L.bed(lambda q: brown(q, 120), .9); clocks(L, 6, .4)
        for i in range(24): L.put(i, metal(260 if i % 2 else 215, .5, 12, .9, .5, .86, .0015), .34, -.15 if i % 2 else .15); L.put(i, thud(70, .22, .5, 20), .45); L.put(i, burst(.03, 900, 5000, 160), .16)
        L.far(3.2, .7, 2000)
    if want("fire"): L = new("fire", 18); L.bed(lambda q: noise(q, 120, 900, 1), .10); [L.put(U(0, 18), burst(U(.006, .03), 900, 9000, U(120, 500), .0003), LOG(.02, .35), U(-.4, .4)) for _ in range(190)]; clocks(L, 2, .5); L.far(.6, .15)
    if want("morning"):
        L = new("morning"); wind(L, 420, .22); L.put(0, walla(23.5, 12), .13, .3)
        for _ in range(26):
            a = U(0, 24); p = U(-1, 1); f = U(2600, 4600); v = LOG(.012, .05)
            for j in range(int(U(2, 7))): t = T(U(.05, .11)); L.put(a + j * U(.10, .15), np.sin(2 * np.pi * np.cumsum(f * (1 + U(-.18, .18) * np.sin(np.pi * t / t[-1]))) / SR) * np.hanning(len(t)), v, p)     # sparrows
        [L.put(U(0, 24), bowl(), .06, U(-.6, .6)) for _ in range(4)]; L.far(1.0, .22)
    return P

# ---------- out ----------
LEVEL = {}      # name -> (maker, takes, loudness in the game: loudest 80 ms, A-weighted, dB)
def add(name, f, takes, db): LEVEL[name] = (f, takes, db)
for g, n in [("wet", 6), ("stone", 6), ("wood", 6), ("metal", 6), ("water", 5)]: add("step_" + g, (lambda g=g: step(g)), n, -27.5 if g != "water" else -25)
add("step_mech", step_mech, 5, -28); add("step_big", lambda: step_mech(True), 4, -23)
for n, f, k, d in [("swing", swing, 5, -24), ("swing_heavy", swing_heavy, 3, -21), ("swing_fist", swing_fist, 3, -24), ("hit", hit, 5, -16.5), ("heavy", heavy, 4, -13.5), ("hit_fist", hit_fist, 4, -15.5), ("hurt", hurt, 3, -16), ("block", block, 3, -16),
    ("kill", kill, 4, -17), ("dodge", dodge, 3, -25), ("jump", jump, 3, -28), ("land", land, 3, -26), ("shot", shot, 4, -18), ("reload", reload, 2, -26), ("lock", lock, 1, -28), ("tele", tele, 3, -19), ("tele_heavy", tele_heavy, 2, -17), ("orb", orb, 2, -22), ("roar", roar, 2, -14),
    ("slam", slam, 3, -14), ("boom", boom, 3, -13), ("break", crash, 3, -17), ("gate_up", lambda: gate(True), 2, -21), ("gate_down", lambda: gate(False), 2, -18), ("pickup", coins, 4, -24), ("heal", heal, 1, -23), ("buy", buy, 2, -22), ("nope", nope, 1, -25), ("stamp", stamp, 2, -19), ("tick", click, 3, -29),
    ("up", lambda: tempo(True), 1, -25), ("down", lambda: tempo(False), 1, -26), ("win", win, 1, -17), ("fall", fall, 1, -16), ("perfect", perfect, 1, -18), ("blink", blink, 2, -19), ("wipe", wipe, 1, -28), ("rush", rush, 2, -19), ("bell", bell_big, 1, -19),
    ("radio", radio, 3, -30), ("radio_lost", radio_lost, 1, -22), ("line_dead", line_dead, 1, -24), ("bowl", bowl, 2, -24), ("give", give, 1, -23), ("mask_off", mask_off, 1, -15), ("vault", vault, 1, -17), ("key_glow", key_glow, 1, -23), ("tear", tear, 1, -19), ("power_down", power_down, 1, -17), ("crowd_up", crowd_up, 1, -22), ("kite", kite, 1, -24)]: add(n, f, k, d)

def aweight(x):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR) ** 2 + 1e-9
    A = 1.2589 * (12194 ** 2 * f ** 2) / ((f + 20.6 ** 2) * np.sqrt((f + 107.7 ** 2) * (f + 737.9 ** 2)) * (f + 12194 ** 2)); return np.fft.irfft(X * A, len(x))
def loud(x, win=.08):
    y = aweight(np.r_[np.zeros(200), x, np.zeros(int(win * SR))]) ** 2; n = int(win * SR); c = np.cumsum(np.r_[0, y]); return 10 * np.log10(((c[n:] - c[:-n]) / n).max() + 1e-12)
BED = -28.0      # places: about 8 dB under the calm music (-20 LUFS)
def lufs(x):
    e = subprocess.run(["ffmpeg", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-af", "ebur128", "-f", "null", "-"], input=x.T.astype("<f4").tobytes(), capture_output=True).stderr.decode(); return float(e.rsplit("I:", 1)[1].split()[0])
def save_wav(path, x):
    from scipy.io import wavfile; wavfile.write(path, SR, (np.clip(x, -1, 1) * 32767).astype(np.int16))
def main():
    global rng
    os.makedirs(SFX, exist_ok=True); os.makedirs(AMB, exist_ok=True)
    for name, (f, takes, db) in LEVEL.items():
        if not name.startswith(ONLY): continue
        for k in range(takes):
            rng = np.random.default_rng(zlib.crc32(("%s%d" % (name, k)).encode())); x = trim(filt(f(), 28)); x = x * 10 ** ((db - loud(x)) / 20); top = np.abs(x).max()
            if top > .97: x = np.tanh(x / .97 * 1.0) * .97 if top < 1.6 else np.tanh(x) * .97
            save_wav("%s/%s_%d.wav" % (SFX, name, k + 1), x); print("%-12s %d  %.2f s  peak %5.1f dB  loud %6.1f" % (name, k + 1, len(x) / SR, 20 * np.log10(np.abs(x).max()), loud(x)))
    rng = np.random.default_rng(9)
    for name, L in places().items():
        x = np.stack([filt(np.r_[c, c], 30)[L.n:] for c in L.x]); x *= .5 / np.abs(x).max(); x *= 10 ** ((BED - lufs(x)) / 20); peak = np.abs(x).max(); x = np.tanh(x / .7) * .7 if peak > .7 else x
        raw = (np.clip(x.T, -1, 1) * 32767).astype("<i2").tobytes(); subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "3", "%s/amb_%s.ogg" % (AMB, name)], input=raw, check=True); print("amb_%s peak %.1f dB" % (name, 20 * np.log10(np.abs(x).max())))
if __name__ == "__main__": main()
