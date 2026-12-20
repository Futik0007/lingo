import sys, wave, subprocess, numpy as np
def voiced_ms(p):
    w = wave.open(p); sr = w.getframerate(); x = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(float)
    hop = int(sr*0.01); r = [np.sqrt(np.mean(x[i:i+hop]**2)) for i in range(0, len(x)-hop, hop)]
    return sum(1 for v in r if v > 0.05*max(r))*10
def render(t, ipa, n):
    subprocess.run(["./render", t, ipa, n+".caf"], stderr=subprocess.DEVNULL); subprocess.run(["afconvert","-f","WAVE","-d","LEI16@22050","-c","1",n+".caf",n+".wav"])
    return voiced_ms(n+".wav")
tests = [l.split("|") for l in sys.argv[1:]]
for i,(t,*ipas) in enumerate(tests):
    print(f"{t:10} plain {render(t,'-',f'L{i}p')}ms  " + "  ".join(f"{a}={render(t,a,f'L{i}_{k}')}ms" for k,a in enumerate(ipas)))
