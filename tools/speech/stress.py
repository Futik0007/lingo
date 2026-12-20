"""Finds syllable nuclei in a rendered word and which one the voice stresses.
Nuclei = peaks of the smoothed loudness envelope over voiced, non-hissing frames, separated by dips.
Score per nucleus = loudness summed over its region (length × loudness); the highest is the heard stress.
usage: stress.py a.wav ...   or import detect(path) -> (n_nuclei, stressed_index, scores)"""
import sys, wave, numpy as np

def envelope(path):
    w = wave.open(path); sr = w.getframerate()
    x = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(float)
    hop, win = int(sr * 0.01), int(sr * 0.025)
    env = []
    for i in range(0, len(x) - win, hop):
        s = x[i:i+win]; rms = np.sqrt(np.mean(s**2))
        ac = np.correlate(s, s, "full")[win-1:]
        voiced = rms > 0 and ac[sr//400:sr//70].max() / (ac[0] + 1e-9) > 0.45
        spec = np.abs(np.fft.rfft(s * np.hanning(win)))**2; f = np.fft.rfftfreq(win, 1/sr)
        low = spec[(f > 250) & (f < 1200)].sum() / (spec.sum() + 1e-9)   # vowels carry energy here
        env.append(rms * low if voiced else 0.0)
    env = np.convolve(env, np.ones(5) / 5, mode="same")
    return env

def detect(path, min_drop=0.22):
    env = envelope(path); peak = env.max() or 1
    # local maxima, then merge neighbours not separated by a dip of at least min_drop of the smaller peak
    idx = [i for i in range(1, len(env) - 1) if env[i] >= env[i-1] and env[i] > env[i+1] and env[i] > 0.12 * peak]
    nuclei = []
    for i in idx:
        if nuclei:
            j = nuclei[-1]; valley = env[j:i+1].min()
            if valley > (1 - min_drop) * min(env[i], env[j]):
                if env[i] > env[j]: nuclei[-1] = i
                continue
        nuclei.append(i)
    # region of each nucleus: between the valleys to its neighbours
    bounds = [0] + [int(np.argmin(env[a:b+1])) + a for a, b in zip(nuclei, nuclei[1:])] + [len(env) - 1]
    scores = [float(env[bounds[k]:bounds[k+1]+1].sum()) for k in range(len(nuclei))]
    stressed = int(np.argmax(scores)) if scores else -1
    return len(nuclei), stressed, scores

if __name__ == "__main__":
    for p in sys.argv[1:]:
        n, s, sc = detect(p); tot = sum(sc) or 1
        print(f"{p:10} nuclei={n} stressed={s+1}  " + " ".join(f"{v/tot*100:.0f}%" for v in sc))
