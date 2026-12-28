"""Nine original adaptive film scores for Borrowed Seconds.

Uses the project's existing additive synth / bell / percussion vocabulary.
No samples or downloads. Both stems have identical circular length and pitch
centre; the game fades the lift stem in at story beats rather than restarting
songs on dialogue advance.

Usage: python tools/music/make_film_scores.py assets/audio/music [film_id]
"""
import sys
import os
from pathlib import Path

# make_music's helpers use its existing positional OUT argument.
output = Path(sys.argv[1])
only = sys.argv[2] if len(sys.argv) > 2 else ""
sys.argv = [sys.argv[0], str(output), str(output)]
import numpy as np
from make_music import (
    SR, Song, hz, sine, saw, bell, kick, tickclock, pad, mix, room, echo, tune,
    MOTHER, _saw
)

MIN = [0, 3, 7]
MAJ = [0, 4, 7]
SUS = [0, 5, 7]
# Scene, BPM, root, four-bar chord cycle, timbre palette, new original phrase.
# Mother is the game's own existing leitmotif; the other phrases are new.
PROFILES = {
    "prologue": (96, 46, [(0,MIN), (1,MAJ), (0,MIN), (-4,MAJ)], "pulse",
                 [(0,1), (2,.5), (1,.5), (7,1), (5,1), (1,2), (0,2)]),
    "memory_m1": (58, 50, [(0,MIN), (-4,MAJ), (5,MIN), (0,SUS)], "fragile",
                  MOTHER[:8]),
    "memory_m2": (92, 57, [(0,MAJ), (5,MAJ), (9,MIN), (7,SUS)], "sunlight",
                  [(7,1), (12,1), (11,.5), (9,.5), (4,2), (7,1), (9,1), (12,1)]),
    "memory_m3": (72, 43, [(0,MIN), (1,MAJ), (6,MIN), (0,SUS)], "ledger",
                  [(0,2), (1,2), (6,1), (5,1), (1,1), (0,1)]),
    "memory_workshop": (90, 53, [(0,MAJ), (9,MIN), (5,MAJ), (7,MAJ)], "playful",
                        [(0,.75), (4,.75), (7,.5), (9,1), (7,1), (4,1), (2,1), (0,2)]),
    "memory_plan": (84, 48, [(0,MIN), (5,MIN), (-4,MAJ), (-5,SUS)], "resolve",
                    [(0,1), (7,1), (5,2), (3,1), (2,1), (7,1), (12,1)]),
    "ending_city": (76, 55, [(0,MAJ), (5,MAJ), (9,MIN), (7,SUS)], "dawn",
                    [(0,2), (4,1), (7,2), (9,1), (7,1), (4,1), (2,2), (0,2)]),
    "ending_table": (64, 50, [(0,MAJ), (9,MIN), (5,MAJ), (0,SUS)], "home",
                     [(4 if v == 3 else 9 if v == 8 else v, d) for v,d in MOTHER[:8]]),
    "ending_extra": (68, 47, [(0,MIN), (3,MAJ), (-2,MAJ), (0,MAJ)], "mercy",
                     [(3,2), (2,1), (0,1), (7,2), (5,2), (4,2), (0,2)]),
}

def pluck(f, dur):
    # Soft body with a little wood/mallet transient, not a harsh synthetic saw.
    n = int(dur*SR)
    t = np.arange(n)/SR
    y = (np.sin(2*np.pi*f*t) + .25*np.sin(2*np.pi*f*2*t)*np.exp(-t*6)
         + .12*np.sin(2*np.pi*f*3.02*t)*np.exp(-t*12))
    return y*np.minimum(t/.008, 1)*np.exp(-t*2.8)*np.clip((dur-t)/.14, 0, 1)*.65

def bow(f, dur):
    return saw(f, dur, .055, .05, .004, .35, .8, .72, .50)

def score(name, spec, seed):
    bpm, root, prog, mood, phrase = spec
    _saw.clear()
    s = Song(bpm, 8, seed)
    r = s.rng
    p = prog*2
    urgent = mood in ("pulse", "ledger", "resolve")
    playful = mood in ("playful", "sunlight")
    warm = mood in ("dawn", "home", "mercy")
    pad(s, "bed", p, root, .055 if urgent else .065, .08 if playful else .12)
    for bar,(off,ch) in enumerate(p):
        beat = bar*4
        bass_f = hz(root-12+off)
        s.put("low",beat,sine(bass_f,3.9*s.beat,.28,1.6,.55,.35),.30 if urgent else .17)
        if urgent:
            # Mechanical pulse is a muted accent; keep the more urgent layer separate.
            for k in range(4):
                s.put("clock",beat+k,tickclock(r,k%2==0),.15,.38*(-1)**k)
            for k in (0,.75,1.5,2.5,3.0):
                s.put("surge",beat+k,saw(bass_f*(2 if k==2.5 else 1),s.beat*.55,.20,9,0,.012,.08,.38,.12),.30)
            for k in (0,2):
                s.put("beat",beat+k,kick(.62),.35 if mood=="ledger" else .62)
        elif playful:
            for k in (0,1.5,2.5,3.5):
                c = (ch+[12])[(int(2*k)+bar)%4]
                s.put("keys",beat+k,pluck(hz(root+12+off+c),s.beat*2),.21,.45*(-1)**int(k))
            for j,c in enumerate(ch):
                s.put("colour",beat+1.0+j*.45,pluck(hz(root+24+off+c),s.beat*2.2),.17,(-.6,0,.6)[j])
        else:
            for j,c in enumerate(ch):
                if bar%2==0 or j==0:
                    s.put("keys",beat+j*1.2,pluck(hz(root+12+off+c),2.3*s.beat),.14,(-.5,0,.5)[j])
            if warm:
                for j,c in enumerate(ch):
                    s.put("colour",beat+j*.15,bow(hz(root+24+off+c),3.8*s.beat),.095,(-.55,0,.55)[j])
            else:
                # Human vulnerability: a barely audible single heartbeat.
                s.put("beat",beat,kick(.44),.25)
    # A scene-specific melody on a different voice/register. Each starts in
    # a quiet phrase; dynamic highlights reveal an answering phrase.
    voice = pluck if playful or mood=="home" else (lambda f,d: bell(f,max(1.9,d*1.6),1.25)) if mood in ("fragile","dawn","mercy") else bow
    tune(s,"motif",phrase,root+(24 if playful else 12),voice,.21 if not urgent else .13,0,1.55 if mood=="fragile" else 1.0)
    answer = list(reversed(phrase[:4])) + phrase[4:]
    tune(s,"answer",answer,root+24,bow if warm or mood=="fragile" else pluck,.16,16,1.0)
    for k in list(s.bus):
        if k in ("bed","colour","motif","answer","keys"):
            s.bus[k] = room(s.bus[k],r,1.35 if playful else 2.3,.21 if playful else .35,4200)
        if k in ("keys","motif","answer"):
            s.bus[k] = echo(s.bus[k],s.beat,.5,.32,.16)
    mix(s,dict(bed=.9,low=.72,keys=.85,clock=.60,motif=.92),f"film_{name}_calm",-24.0)
    mix(s,dict(surge=1,beat=.75,colour=.9,answer=.9),f"film_{name}_lift",-23.0)

if __name__ == "__main__":
    output.mkdir(parents=True,exist_ok=True)
    for i,(name, spec) in enumerate(PROFILES.items()):
        if not only or only==name:
            score(name,spec,120+i)
