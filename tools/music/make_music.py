"""Borrowed Seconds soundtrack, dark synth, made from nothing but maths (no samples, nothing to license).
usage: make_music.py <out folder for .ogg loops> <out folder for sfx .wav> [only this track]
Every note is placed on a circle as long as the loop, and so is the echo and the room, so each loop has no seam.
Each act has two layers that start together: *_calm (walking) and *_fight (drums, bass drive, lead); the game fades the second one in.
The tune MOTHER runs through everything: bells in the memories, a cold lead for the Regent, warm in the last morning."""
import sys, os, subprocess, zlib
import numpy as np
from scipy.signal import fftconvolve, butter, sosfilt
SR = 32000
OUT, SFX = sys.argv[1], sys.argv[2]
ONLY = sys.argv[3] if len(sys.argv) > 3 else ""
MOTHER = [(0, 1.5), (3, .5), (7, 2), (5, 1), (3, 1), (2, 1.5), (3, .5), (0, 4), (0, 1.5), (3, .5), (8, 2), (7, 1), (5, 1), (3, 1.5), (2, .5), (0, 4)]

def hz(m): return 440.0 * 2 ** ((m - 69) / 12)

class Song:
    def __init__(s, bpm, bars, seed=1):
        s.bpm, s.bars, s.beat = bpm, bars, 60.0 / bpm
        s.n = int(round(bars * 4 * s.beat * SR)); s.rng = np.random.default_rng(seed); s.bus = {}
    def track(s, name): return s.bus.setdefault(name, np.zeros((2, s.n), np.float32))
    def put(s, name, beat, x, vol=1.0, pan=0.0):
        t = s.track(name); a = int(round(beat * s.beat * SR)) % s.n
        idx = (a + np.arange(len(x))) % s.n
        l, r = np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)
        np.add.at(t[0], idx, (x * vol * l * 1.2).astype(np.float32)); np.add.at(t[1], idx, (x * vol * r * 1.2).astype(np.float32))

def env(n, a, d, sus, r):
    t = np.arange(n) / SR; T = n / SR
    e = np.minimum(t / max(a, 1e-4), 1.0) * (sus + (1 - sus) * np.exp(-np.maximum(t - a, 0) / max(d, 1e-4)))
    return e * np.clip((T - t) / max(r, 1e-4), 0, 1)

_saw = {}
def saw(f, dur, bright=1.0, close=0.0, det=0.0, a=.004, d=.2, sus=.6, r=.03, phase=0.0, odd=False):
    """Additive saw / square. bright = how open the filter is, close = how fast it shuts."""
    key = (round(f, 3), round(dur, 4), bright, close, det, a, d, sus, r, odd, phase)
    if key in _saw: return _saw[key]
    n = int(dur * SR); t = np.arange(n) / SR; y = np.zeros(n)
    for m in ([1 - det, 1 + det] if det else [1.0]):
        k = 1
        while k * f * m < min(SR * .45, 9000) and k <= 48:
            fc = 400 + 7000 * bright
            amp = 1 / k / (1 + (k * f / fc) ** 2)
            if amp > .0015: y += amp * np.exp(-close * t * (k - 1) * .35) * np.sin(2 * np.pi * k * f * m * t + phase * k)
            k += 2 if odd else 1
    y = y * env(n, a, d, sus, r) * (.5 if det else .8); _saw[key] = y
    return y

def sine(f, dur, a=.005, d=.3, sus=.5, r=.05): n = int(dur * SR); return np.sin(2 * np.pi * f * np.arange(n) / SR) * env(n, a, d, sus, r)
def bell(f, dur, dark=1.0):
    n = int(dur * SR); t = np.arange(n) / SR
    return sum(a * np.exp(-t * q * dark) * np.sin(2 * np.pi * f * h * t) for h, a, q in [(1, 1, 1.3), (2.0, .45, 2.2), (2.99, .28, 3.4), (4.2, .16, 5), (5.4, .08, 8)]) * np.minimum(t / .003, 1) * np.clip((dur - t) / .1, 0, 1) * .5
def noise(rng, dur, lo, hi):
    x = rng.standard_normal(int(dur * SR) + 200); return sosfilt(butter(2, [lo, min(hi, SR * .48)], 'band', fs=SR, output='sos'), x)[200:]
def kick(p=1.0):
    t = np.arange(int(.34 * SR)) / SR; f = 46 + 120 * p * np.exp(-t * 38)
    return np.tanh(2.0 * np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 9)) * .9
def snare(rng):
    n = noise(rng, .26, 900, 9000); t = np.arange(len(n)) / SR
    gate = np.where(t < .16, np.exp(-t * 6), np.exp(-.96) * np.exp(-(t - .16) * 60))
    return n * gate * .55 + np.sin(2 * np.pi * 185 * t) * np.exp(-t * 26) * .5
def hat(rng, dur=.05): n = noise(rng, dur + .02, 7000, 14000); return n * np.exp(-np.arange(len(n)) / SR * (3.2 / dur)) * .28
def tickclock(rng, hi=True):
    t = np.arange(int(.05 * SR)) / SR; return (np.sin(2 * np.pi * (2300 if hi else 1750) * t) * .5 + noise(rng, .05, 3000, 9000)[:len(t)] * .3) * np.exp(-t * 110)

def room(x, rng, secs, wet, hi=5000):
    n = int(secs * SR); L = x.shape[1]; out = x.copy()
    sos = butter(1, [180, hi], 'band', fs=SR, output='sos')
    for c in range(2):
        ir = sosfilt(sos, rng.standard_normal(n)) * np.exp(-np.arange(n) / SR * 6.2 / secs); ir /= np.sqrt((ir ** 2).sum())
        w = fftconvolve(x[c], ir); y = np.zeros(L)
        for i in range(0, len(w), L): seg = w[i:i + L]; y[:len(seg)] += seg
        out[c] += wet * y
    return out
def echo(x, beat, steps=.75, fb=.42, wet=.35):
    y = x.copy(); g = wet
    for k in range(1, 6): y += g * np.roll(x[::-1] if k % 2 else x, int(k * steps * beat * SR), axis=1); g *= fb
    return y
def duck(s, beats, depth=.6, rel=.22):
    g = np.ones(s.n)
    for b in beats:
        a = int(b * s.beat * SR) % s.n; k = np.arange(int(rel * 2.2 * SR)); i = (a + k) % s.n
        g[i] = np.minimum(g[i], 1 - depth * np.exp(-k / SR / rel * 2.2))
    return g
def mix(s, vols, name, lufs=-19.0):
    y = sum(s.bus[k] * v for k, v in vols.items() if k in s.bus)
    y = np.tanh(y * 1.15) / 1.15
    rms = np.sqrt((y ** 2).mean()); y *= 10 ** (lufs / 20) / max(rms, 1e-6)
    p = np.abs(y).max(); y = np.tanh(y / .92) * .92 if p > .9 else y
    raw = (np.clip(y.T, -1, 1) * 32767).astype('<i2').tobytes()
    q = f'{OUT}/{name}.ogg'
    subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-f', 's16le', '-ar', str(SR), '-ac', '2', '-i', '-', '-c:a', 'libvorbis', '-q:a', '3', q], input=raw, check=True)
    print(f'{name:16s} {s.n / SR:5.1f}s rms {20 * np.log10(np.sqrt((y ** 2).mean())):.1f} peak {np.abs(y).max():.2f} seam {np.abs(y[:, 0] - y[:, -1]).max():.3f} {os.path.getsize(q) // 1024} kB')

MIN = [0, 3, 7]; MAJ = [0, 4, 7]
def pad(s, name, prog, root, bright=.10, vol=.10, oct=0, per=4):
    for i, (off, ch) in enumerate(prog):
        for j, c in enumerate(ch + [12]):
            f = hz(root + 12 + 12 * oct + off + c)
            s.put(name, i * per, saw(f, per * s.beat + .8, bright, 0, .0045, .9, 2.5, .8, .9, phase=j), vol, (-.6, .5, -.2, .3, 0)[j])
def tune(s, name, notes, root, voice, vol, start=0, step=1.0, scale=None):
    b = start
    for iv, d in notes:
        if scale: iv = scale.get(iv, iv)
        s.put(name, b, voice(hz(root + iv), d * step * s.beat), vol, .15 * np.sin(b)); b += d * step

def act(name, bpm, root, prog, seed, clock=False, sea=False, heavy=False):
    s = Song(bpm, 16, seed); r = s.rng; P = prog * (16 // len(prog)); pad(s, 'pad', P, root, .09 if not heavy else .12, .085)
    kicks = [b for b in range(64)]
    for bar, (off, ch) in enumerate(P):
        B = bar * 4; f = hz(root - 12 + off)
        for k in range(4): s.put('sub', B + k, sine(f, s.beat * .95, .01, .5, .6, .08), .34)          # calm pulse
        for k in range(8):                                                                            # calm arp, few notes
            if (k * 3 + bar) % 8 < (4 if bar % 8 < 4 else 5):
                c = (ch + [12, 12 + ch[1]])[(k * 2 + bar) % 5]; s.put('arp', B + k * .5, saw(hz(root + 12 + off + c), .30, .22, 9, 0, .003, .1, .2, .05, odd=True), .15, .5 * (-1) ** k)
        for k in range(16):                                                                           # fight: rolling 16th bass
            o = 12 if k % 4 == 2 or (bar % 4 == 3 and k > 11) else 0
            s.put('bass', B + k * .25, saw(hz(root - 12 + off + o), s.beat * .25, .16 + .10 * (k % 4 == 0) + .012 * bar, 22, .003, .002, .09, .45, .02), .40 if k % 4 else .28)
        for k in range(4): s.put('kick', B + k, kick(), .85)
        if heavy: s.put('kick', B + 2.75, kick(.7), .55)
        for k in (1, 3): s.put('snare', B + k, snare(r), .62)
        for k in range(8): s.put('hat', B + k * .5 + .25 * (k % 2 == 1 and bar % 2), hat(r, .05 if k % 4 != 3 else .16), .5, .25)
        if bar % 8 == 7:
            for k in range(6): s.put('snare', B + 2.5 + k * .25, snare(r) * (.4 + .1 * k), .5)
        for k in range(16):                                                                           # fight arp
            c = (ch + [12])[[0, 1, 2, 3, 2, 1, 3, 2][(k + bar) % 8]]; s.put('arp2', B + k * .25, saw(hz(root + 12 + off + c), .16, .42, 14, .004, .002, .07, .25, .03), .11, .55 * (-1) ** k)
        if clock:
            for k in range(8): s.put('clock', B + k * .5, tickclock(r, k % 2 == 0), .5, .4 * (-1) ** k)
        if sea and bar % 4 == 0:
            n = noise(r, 4 * 4 * s.beat, 200, 1400); t = np.linspace(0, 1, len(n)); s.put('sea', B, n * np.sin(np.pi * t) ** 2, .10, -.4 + .2 * (bar % 8))
    lead = lambda f, d: saw(f, d * .96, .34, 1.2, .005, .03, .5, .7, .08)
    tune(s, 'lead', MOTHER, root + 24, lead, .15, 32)
    tune(s, 'bells', MOTHER[:8], root + 24, lambda f, d: bell(f, 2.6), .13, 0, 2.0)
    g = duck(s, kicks)
    for k in ('bass', 'arp2', 'lead'): s.bus[k] *= g ** (1.0 if k == 'bass' else .5)
    s.bus['pad2'] = s.bus['pad'] * g
    for k, sec, w in (('pad', 3.0, .5), ('snare', .9, .30), ('arp2', 1.4, .25), ('bells', 3.2, .6), ('lead', 2.0, .4)): s.bus[k] = room(s.bus[k], r, sec, w)
    for k in ('arp', 'lead', 'bells'): s.bus[k] = echo(s.bus[k], s.beat)
    mix(s, dict(pad=1, sub=.8, arp=.9, bells=.8, clock=.55, sea=1), f'{name}_calm', -21)
    mix(s, dict(bass=1, kick=1, snare=.9, hat=.8, arp2=1, lead=1), f'{name}_fight', -17.5)

def boss(name, bpm, root, prog, seed, choir=False):
    s = Song(bpm, 16, seed); r = s.rng; P = prog * (16 // len(prog)); pad(s, 'pad', P, root, .16, .10); K = []
    for bar, (off, ch) in enumerate(P):
        B = bar * 4
        for k in range(16):
            if k % 8 in (0, 3, 6) or k % 2 == 0: s.put('bass', B + k * .25, saw(hz(root - 12 + off + (12 if k in (6, 14) else (1 if k == 15 and bar % 2 else 0))), s.beat * .24, .34, 14, .006, .002, .10, .55, .02), .42)
        for k in (0, .75, 1.5, 2, 2.75, 3.5) if bar % 4 != 3 else (0, .5, 1, 1.5, 2, 2.5, 3, 3.5): s.put('kick', B + k, kick(1.1), .85); K.append(B + k)
        for k in (1, 3): s.put('snare', B + k, snare(r), .75)
        for k in range(16): s.put('hat', B + k * .25, hat(r, .035 if k % 4 else .10), .42, -.3)
        for k in range(16): s.put('arp', B + k * .25, saw(hz(root + 12 + off + (ch + [12, 12 + ch[1], 12 + ch[2]])[(k * 5 + bar) % 6]), .15, .5, 10, .004, .002, .06, .3, .03, odd=True), .10, .6 * (-1) ** k)
        if bar % 2 == 0:
            for j, c in enumerate([0] + ch): s.put('stab', B, saw(hz(root + off + c), s.beat * 1.4, .5, 5, .008, .003, .25, .3, .1), .16, .3 * (-1) ** j)
        if choir:
            for j, c in enumerate(ch): 
                n = int(4 * s.beat * SR) + 8000; t = np.arange(n) / SR; f = hz(root + 12 + off + c); v = 1 + .006 * np.sin(2 * np.pi * (4.7 + j * .3) * t)
                y = sum(a * np.sin(2 * np.pi * f * h * np.cumsum(v) / SR) for h, a in ((1, 1), (2, .6), (3, .5), (4, .18), (5, .12)))
                s.put('choir', B, y * env(n, .5, 3, .8, .4), .085, (-.5, 0, .5)[j])
    tune(s, 'lead', MOTHER, root + 12 if choir else root + 24, lambda f, d: saw(f, d * .97, .5, .8, .007, .02, .6, .75, .06), .17, 0)
    tune(s, 'lead', MOTHER, root + 24, lambda f, d: saw(f, d * .97, .55, .8, .007, .02, .6, .75, .06), .16, 32)
    g = duck(s, K, .5, .14)
    for k in ('bass', 'arp', 'pad'): s.bus[k] *= g
    for k, sec, w in (('pad', 2.4, .4), ('snare', .8, .3), ('stab', 1.8, .4), ('lead', 1.8, .4), ('choir', 3.5, .7), ('arp', 1.2, .2)):
        if k in s.bus: s.bus[k] = room(s.bus[k], r, sec, w)
    s.bus['lead'] = echo(s.bus['lead'], s.beat)
    mix(s, dict(pad=.9, bass=1, kick=1, snare=.9, hat=.7, arp=.9, stab=.9, lead=1, choir=1.1), name, -17)

def quiet(name, bpm, root, prog, seed, major=False, bars=16):
    s = Song(bpm, bars, seed); r = s.rng; P = prog * (bars // len(prog)); pad(s, 'pad', P, root, .06 if not major else .10, .10)
    for bar, (off, ch) in enumerate(P):
        s.put('sub', bar * 4, sine(hz(root - 12 + off), 3.6 * s.beat, .2, 2, .6, .6), .26)
        for k in range(4 if not major else 8):
            c = (ch + [12])[(k * (1 if major else 3) + bar) % 4]; s.put('keys', bar * 4 + k * (1 if not major else .5), bell(hz(root + 12 + off + c), 1.8, 1.6), .10, .4 * (-1) ** k)
    sc = {3: 4, 8: 9} if major else None
    tune(s, 'bells', MOTHER, root + 24, lambda f, d: bell(f, 3.2, .8), .22, 0, 1.0, sc)
    if bars * 4 >= 64: tune(s, 'bells', MOTHER, root + (24 if not major else 12), lambda f, d: bell(f, 3.2, .8), .18, 32, 1.0, sc)
    for k, sec, w in (('pad', 3.5, .6), ('keys', 2.6, .5), ('bells', 3.8, .7)): s.bus[k] = room(s.bus[k], r, sec, w)
    s.bus['bells'] = echo(s.bus['bells'], s.beat)
    mix(s, dict(pad=1, sub=.9, keys=.8, bells=1), name, -21)

i, VI, III, VII, iv, v_, bII = (0, MIN), (-4, MAJ), (3, MAJ), (-2, MAJ), (5, MIN), (-5, MIN), (1, MAJ)
JOBS = {
 'market': lambda: act('market', 112, 50, [i, VI, III, VII], 11),
 'tide': lambda: act('tide', 104, 48, [i, i, VI, VII], 12, sea=True),
 'row': lambda: act('row', 116, 52, [i, iv, VI, v_], 13, clock=True),
 'tower': lambda: act('tower', 120, 50, [i, bII, i, VI], 14, clock=True, heavy=True),
 'boss': lambda: boss('boss', 128, 50, [i, i, bII, VII], 21),
 'regent': lambda: boss('regent', 134, 50, [i, VI, bII, v_], 22, choir=True),
 'title': lambda: quiet('title', 72, 50, [i, VI, III, VII], 31),
 'memory': lambda: quiet('memory', 60, 50, [i, VI, iv, i], 32, bars=8),
 'morning': lambda: quiet('morning', 76, 50, [(0, MAJ), (5, MAJ), (9, MIN), (7, MAJ)], 33, major=True)}

def effects():
    r = np.random.default_rng(5)
    def T(d): return np.arange(int(d * SR)) / SR
    def sweep(a, b, d, q=1.0): t = T(d); return np.sin(2 * np.pi * np.cumsum(a * (b / a) ** ((t / d) ** q)) / SR)
    def nz(d, lo, hi): return noise(r, d, lo, hi)[:int(d * SR)]
    def fade(x, a, k): t = np.arange(len(x)) / SR; return x * np.minimum(t / a, 1) * np.exp(-t * k) * np.clip((len(x) / SR - t) / .01, 0, 1)
    F = {
     'tele': fade(sweep(300, 760, .35) * .5 + sweep(303, 768, .35) * .3, .06, 3), 'tele_heavy': fade(np.tanh(2 * sweep(70, 190, .6)) * .6 + nz(.6, 200, 1200) * .25, .12, 1.8),
     'orb': fade(sweep(700, 1500, .5) * .4 + sweep(1050, 2250, .5) * .2, .05, 4), 'block': fade(nz(.16, 1800, 9000) * .8 + np.sin(2 * np.pi * 1430 * T(.16)) * .5 + np.sin(2 * np.pi * 2210 * T(.16)) * .3, .001, 26),
     'break': fade(nz(.6, 300, 7000) * .8 + np.tanh(3 * sweep(160, 45, .6)) * .7, .001, 7), 'roar': fade(np.tanh(4 * (sweep(120, 48, 1.3) * .6 + sweep(127, 50, 1.3) * .5)) * .6 + nz(1.3, 120, 900) * .5, .09, 1.9),
     'pickup': np.concatenate([fade(bell(hz(81), .09), .001, 6), fade(bell(hz(88), .30), .001, 6)]), 'blink': fade(sweep(1700, 180, .30) * .4 + nz(.30, 1500, 9000) * .4, .01, 9),
     'stamp': fade(kick(1.3)[:int(.24 * SR)] + nz(.24, 200, 3000) * .5, .001, 14), 'tick': fade(tickclock(r), .0005, 30),
     'up': np.concatenate([fade(saw(hz(n), .07, .5, 6), .002, 8) for n in (74, 77, 81)]), 'down': np.concatenate([fade(saw(hz(n), .09, .3, 6), .002, 8) for n in (69, 65)]),
     'swing': fade(nz(.17, 700, 4200) * .8, .045, 16), 'hit': fade(kick(1.5)[:int(.15 * SR)] * .9 + nz(.15, 900, 7000) * .7, .0008, 24),
     'heavy': fade(kick(1.8)[:int(.30 * SR)] + nz(.30, 250, 5000) * .8 + np.tanh(3 * sweep(210, 50, .3)) * .4, .0008, 13), 'hurt': fade(np.tanh(3 * sweep(260, 70, .26)) * .7 + nz(.26, 300, 2500) * .5, .002, 11),
     'dodge': fade(nz(.22, 1200, 9000) * .5, .06, 13), 'perfect': fade(bell(hz(86), .8) + bell(hz(93), .8) * .7 + sweep(2400, 700, .8) * .12, .001, 3.5),
     'fall': fade(sweep(420, 38, 1.4, .6) * .7 + nz(1.4, 100, 700) * .25, .02, 2.0), 'win': np.concatenate([fade(bell(hz(n), .22), .001, 3) for n in (74, 77, 81)] + [fade(bell(hz(86), 1.4), .001, 1.8)])}
    import wave
    for k, x in F.items():
        x = np.asarray(x); x = x / np.abs(x).max() * .82; w = wave.open(f'{SFX}/{k}.wav', 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes()); w.close()
    print(len(F), 'effects')

if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True); os.makedirs(SFX, exist_ok=True)
    if ONLY in ('', 'sfx'): effects()
    for k, f in JOBS.items():
        if ONLY in ('', k): _saw.clear(); f()
