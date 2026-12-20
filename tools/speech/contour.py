"""Loudness per 20 ms (rms/100) for each file, to see which syllable is strongest (the heard stress)."""
import sys, wave, numpy as np
for p in sys.argv[1:]:
    w = wave.open(p); sr = w.getframerate(); x = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(float)
    hop = int(sr * 0.02)
    r = [int(np.sqrt(np.mean(x[i:i+hop]**2)) / 100) for i in range(0, len(x) - hop, hop)]
    r = [v for v in r if v > 2]
    print(f"{p:10} {' '.join(map(str, r))}")
