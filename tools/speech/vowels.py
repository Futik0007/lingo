"""Per voiced segment (≈ one syllable's vowel): start ms, length ms, peak loudness, mean F1/F2.
Vowel guide for this voice: a ≈ F1 600-1000/F2 1100-1700, и ≈ F1 <400/F2 >2300, ы ≈ F2 1500-2000, о/у ≈ F2 <1200.
usage: vowels.py a.wav b.wav ...   (or import segments())"""
import sys, wave, numpy as np

def lpc(x, order):
    r = np.correlate(x, x, "full")[len(x)-1:len(x)+order]
    a = np.zeros(order + 1); a[0] = 1; e = r[0]
    for i in range(1, order + 1):
        k = -(r[i] + np.dot(a[1:i], r[i-1:0:-1])) / e
        new = a.copy()
        for j in range(1, i): new[j] = a[j] + k * a[i-j]
        new[i] = k; a = new; e *= (1 - k * k)
    return a

def formants(seg, sr):
    seg = np.append(seg[0], seg[1:] - 0.63 * seg[:-1]) * np.hamming(len(seg))
    roots = [z for z in np.roots(lpc(seg, 2 + sr // 1000)) if np.imag(z) > 0 and abs(z) > 0.8]
    f = sorted(np.angle(z) * sr / (2 * np.pi) for z in roots)
    f = [v for v in f if v > 180]
    return (f[0], f[1]) if len(f) >= 2 else (None, None)

def segments(path):
    w = wave.open(path); sr = w.getframerate()
    x = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(float)
    hop, win = int(sr * 0.01), int(sr * 0.03)
    frames = []
    for i in range(0, len(x) - win, hop):
        s = x[i:i+win]; rms = np.sqrt(np.mean(s**2))
        ac = np.correlate(s, s, "full")[win-1:]; lo, hi = sr // 400, sr // 70
        voiced = rms > 0 and ac[lo:hi].max() / (ac[0] + 1e-9) > 0.5
        spec = np.abs(np.fft.rfft(s * np.hanning(win)))**2; f = np.fft.rfftfreq(win, 1/sr)
        hiss = spec[f > 3000].sum() / (spec.sum() + 1e-9)
        frames.append((rms, voiced and hiss < 0.3, s))
    peak = max(r for r, _, _ in frames)
    segs, cur = [], []
    for k, (rms, v, s) in enumerate(frames):
        if v and rms > 0.15 * peak: cur.append(k)
        elif cur: segs.append(cur); cur = []
    if cur: segs.append(cur)
    out = []
    for sg in segs:
        if len(sg) < 4: continue
        fs = [formants(frames[k][2], sr) for k in sg[1:-1] or sg]
        fs = [f for f in fs if f[0]]
        f1 = np.median([f[0] for f in fs]) if fs else 0; f2 = np.median([f[1] for f in fs]) if fs else 0
        out.append(dict(start=sg[0]*10, ms=len(sg)*10, loud=int(max(frames[k][0] for k in sg)/peak*100), f1=int(f1), f2=int(f2)))
    return out

if __name__ == "__main__":
    for p in sys.argv[1:]:
        print(f"{p:10}", "  ".join(f"[{s['ms']}ms {s['loud']}% {s['f1']}/{s['f2']}]" for s in segments(p)))
