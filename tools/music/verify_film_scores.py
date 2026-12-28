"""Decode the actual shipped OGGs, checking sample counts and mix headroom."""
import hashlib
import re
import subprocess
from pathlib import Path
import numpy as np

root = Path(__file__).resolve().parents[2]
music = root/"assets/audio/music"
source = (root/"core/music.gd").read_text()
cue_block = source.split("const FILM_CUES :=", 1)[1].split("static var me:", 1)[0]
rows = re.findall(r'"([a-z0-9_]+)": \{([^\n]+)\}', cue_block)
assert len(rows) == 9, "expected nine film scores"
seen = set()
def decode(path):
    seen.add(hashlib.sha256(path.read_bytes()).hexdigest())
    raw = subprocess.check_output(["ffmpeg","-nostdin","-v","error","-i",str(path),"-f","f32le","-ar","32000","-ac","2","-"])
    y = np.frombuffer(raw,np.float32).reshape(-1,2)
    assert len(y) > 32000*10 and np.all(np.isfinite(y)), f"invalid decoded samples: {path}"
    return y

for name, text in rows:
    base = decode(music/f"film_{name}_calm.ogg")
    lift = decode(music/f"film_{name}_lift.ogg")
    assert base.shape == lift.shape, f"{name} phase alignment"
    peaks, levels = [], []
    cues = re.findall(r"\[(-?[0-9.]+), (-?[0-9.]+), ([0-9.]+)\]", text)
    for a,b,_ in cues:
        y = base*10**(float(a)/20) + lift*10**(float(b)/20)
        peaks.append(np.max(np.abs(y)))
        levels.append(20*np.log10(max(1e-8,np.sqrt(np.mean(y*y)))))
    assert max(peaks) < .9, f"{name} insufficient mix headroom"
    assert max(levels)-min(levels) >= 4.0, f"{name} insufficient cinematic contrast"
    # The circular-loop endpoint must not have an unusually large click.
    for y in (base,lift):
        seam = np.max(np.abs(y[-1]-y[0]))
        assert seam < max(.035, 6*np.percentile(np.abs(np.diff(y,axis=0)),99.9)), (name,seam)
    print(f"{name:<18} {len(base)/32000:5.2f}s  {len(cues)} cues  contrast={max(levels)-min(levels):4.1f}dB  peak={max(peaks):.3f}")
assert len(seen)==18, "all stems must have unique encoded content"
print("FILM AUDIO PASS: 18 decoded, phase aligned, distinct stems")
