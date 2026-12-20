"""Renders a reduced vowel V after consonant C in three positions and reports what the voice makes of it.
  pretonic: k C V ˈka    posttonic: ˈka C V k    final: ˈka C V
Last number: the vowel's weight relative to the stressed one (above 1.0 = it sounds stressed).
Class: A = a-like (F1>=480), I = i-like (F1<450 & F2>=2100), Y = ы/schwa (F2 1400-2100), U = o/u (F2<1400 & F1<480)
usage: python3 -I contexts.py"""
import subprocess, os, tempfile, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from vowels import formants
from stress import envelope, detect
import wave, numpy as np

def nuclei_info(path):
    """Per nucleus: peak loudness share, region length, F1/F2 measured at the vowel centre (±2 frames)."""
    env = envelope(path)
    n, _, scores = detect(path)
    w = wave.open(path); sr = w.getframerate()
    x = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(float)
    hop, win = int(sr * 0.01), int(sr * 0.025)
    peak = env.max() or 1
    idx = [i for i in range(1, len(env) - 1) if env[i] >= env[i-1] and env[i] > env[i+1] and env[i] > 0.12 * peak]
    # reuse detect's merging by taking the highest peak inside each scored region
    out = []
    total = sum(scores) or 1
    # recompute regions like detect()
    nuc = []
    for i in idx:
        if nuc:
            j = nuc[-1]; valley = env[j:i+1].min()
            if valley > 0.78 * min(env[i], env[j]):
                if env[i] > env[j]: nuc[-1] = i
                continue
        nuc.append(i)
    bounds = [0] + [int(np.argmin(env[a:b+1])) + a for a, b in zip(nuc, nuc[1:])] + [len(env) - 1]
    for k, c in enumerate(nuc):
        fs = [formants(x[(c+d)*hop:(c+d)*hop+win], sr) for d in (-2, -1, 0, 1, 2) if 0 <= (c+d)*hop and (c+d)*hop+win < len(x)]
        fs = [f for f in fs if f[0]]
        f1 = int(np.median([f[0] for f in fs])) if fs else 0; f2 = int(np.median([f[1] for f in fs])) if fs else 0
        region = bounds[k+1] - bounds[k]
        out.append(dict(ms=region * 10, share=scores[k] / total if k < len(scores) else 0, f1=f1, f2=f2))
    return out
HERE = os.path.dirname(os.path.abspath(__file__))
tmp = os.path.join(tempfile.mkdtemp(), "c")

def render(ipa):
    for e in (".caf", ".wav"):
        if os.path.exists(tmp + e): os.remove(tmp + e)
    subprocess.run([os.path.join(HERE, "render"), "папа", ipa, tmp + ".caf"], stderr=subprocess.DEVNULL, timeout=30)
    subprocess.run(["afconvert", "-f", "WAVE", "-d", "LEI16@22050", "-c", "1", tmp + ".caf", tmp + ".wav"], timeout=30)
    return nuclei_info(tmp + ".wav")

def cls(s):
    if s["f1"] >= 480: return "A"
    if s["f1"] < 450 and s["f2"] >= 2100: return "I"
    if s["f2"] >= 1400: return "Y"
    return "U"

CONS = {"hard": "b", "soft": "bʲ", "j": "j", "sh": "ʃ", "zh": "ʒ", "ts": "ts", "ch": "tʃʲ", "l": "l"}
VOWELS = ["ɤ", "ʌ", "a", "ə", "ɪ"]
POS = {"pre": lambda c, v: f"k{c}{v}ˈka", "post": lambda c, v: f"ˈka{c}{v}k", "final": lambda c, v: f"ˈka{c}{v}"}
print("cons  pos    " + "  ".join(f"{v:>14}" for v in VOWELS))
for cname, c in CONS.items():
    for pname, make in POS.items():
        cells = []
        for v in VOWELS:
            segs = render(make(c, v))
            if len(segs) < 2: cells.append(f"{'?'+str(len(segs)):>14}"); continue
            s = segs[0] if pname == "pre" else segs[-1] if pname == "final" else segs[1] if len(segs) > 1 else segs[-1]
            stressed = segs[1] if pname == "pre" else segs[0]
            rel = s["share"] / max(stressed["share"], 1e-6)
            cells.append(f"{cls(s)} {s['f1']:>3}/{s['f2']:<4} {rel:.1f}")
        print(f"{cname:5} {pname:6} " + "  ".join(f"{c:>14}" for c in cells))
