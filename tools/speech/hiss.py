import sys, wave, numpy as np
# prints per 10 ms frame: '#' strong high-band (>3 kHz) noise share, '.' voiced/low, ' ' silence
for p in sys.argv[1:]:
    w = wave.open(p); sr = w.getframerate(); x = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(float)
    hop, win = int(sr*0.01), int(sr*0.02); out = []; hi_ms = 0
    mx = max(np.sqrt(np.mean(x[i:i+win]**2)) for i in range(0, len(x)-win, hop))
    for i in range(0, len(x)-win, hop):
        seg = x[i:i+win]*np.hanning(win); spec = np.abs(np.fft.rfft(seg))**2; f = np.fft.rfftfreq(win, 1/sr)
        tot = spec.sum() + 1e-9; hi = spec[f > 3000].sum()/tot; rms = np.sqrt(np.mean(x[i:i+win]**2))
        if rms < 0.02*mx: out.append(" ")
        elif hi > 0.5: out.append("#"); hi_ms += 10
        else: out.append(".")
    print(f"{p:12} {hi_ms:4d}ms |{''.join(out)}|")
