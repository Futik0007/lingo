import sys, wave, numpy as np
def lpc(x, order):
    r = np.correlate(x, x, "full")[len(x)-1:len(x)+order]
    a = np.zeros(order+1); a[0] = 1; e = r[0]
    for i in range(1, order+1):
        k = -(r[i] + np.dot(a[1:i], r[i-1:0:-1])) / e
        a[1:i+1] = a[1:i+1] + k * np.concatenate([a[i-1:0:-1], [1]]) if False else a[1:i+1]
        new = a.copy()
        for j in range(1, i): new[j] = a[j] + k * a[i-j]
        new[i] = k; a = new; e *= (1 - k*k)
    return a
for p in sys.argv[1:]:
    w = wave.open(p); sr = w.getframerate(); x = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(float)
    x = np.append(x[0], x[1:] - 0.63*x[:-1])  # pre-emphasis
    hop, win = int(sr*0.02), int(sr*0.025); peak = None
    rows = []
    rms_all = [np.sqrt(np.mean(x[i:i+win]**2)) for i in range(0, len(x)-win, hop)]; mx = max(rms_all)
    for n, i in enumerate(range(0, len(x)-win, hop)):
        if rms_all[n] < 0.3*mx: continue
        seg = x[i:i+win] * np.hamming(win)
        a = lpc(seg, 10); roots = [r for r in np.roots(a) if np.imag(r) > 0]
        f = sorted(np.angle(roots) * sr / (2*np.pi)); f = [v for v in f if v > 200]
        if len(f) >= 2: rows.append(f"{int(f[0])}/{int(f[1])}")
    print(f"{p:12}", " ".join(rows))
