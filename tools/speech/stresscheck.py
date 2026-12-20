"""Renders Russian words with the Mac's Milena voice and records which syllable the voice stresses.
  validate: words rendered with our IPA (stress known) -> does the detector find it?
  native:   words rendered as plain text -> does the voice's own stress match the dictionary?
Results append to a TSV cache (skips forms already done), so runs can be stopped and resumed.
usage: python3 -I stresscheck.py validate|native OUT.tsv [limit]"""
import sqlite3, subprocess, os, sys, random, unicodedata, tempfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from stress import detect

HERE = os.path.dirname(os.path.abspath(__file__))
DB = os.path.join(HERE, "../../Shared/Resources/slovo.sqlite")
# Keep in sync with Speaker.speechSubstitutions (Shared/Speech.swift).
SUB = [("t͡ɕə","tʃʲʌ"),("ɕːə","ʃʲʌ"),("ʂə","ʃʌ"),("ʐə","ʒʌ"),("t͡ɕ","tʃʲ"),("ɕː","ʃʲ"),("ɕ","ʃʲ"),("ʂ","ʃ"),("ʐ","ʒ"),("ɫ","l"),("ɐ","ʌ"),("ə","ɤ"),("ʊ","u")]
IPA_VOWELS = set("aeiouɨɪəɐʊɛʌɤ")
RU_VOWELS = set("аеёиоуыэюя")
ACUTE = "́"

def speech_ipa(s):
    for a, b in SUB: s = s.replace(a, b)
    return s

def expected_from_lemma(lemma):
    """(syllable count, stressed index) from the accented spelling; None if not marked."""
    vowels = [i for i, c in enumerate(lemma) if c.lower() in RU_VOWELS]
    n = len(vowels)
    if "ё" in lemma.lower(): return n, [k for k, i in enumerate(vowels) if lemma[i].lower() == "ё"][0]
    if ACUTE not in lemma: return n, None
    pos = lemma.index(ACUTE) - 1
    return n, vowels.index(pos) if pos in vowels else None

def render(text, ipa, tmp):
    caf, wav = tmp + ".caf", tmp + ".wav"
    for f in (caf, wav):
        if os.path.exists(f): os.remove(f)
    subprocess.run([os.path.join(HERE, "render"), text, ipa, caf], stderr=subprocess.DEVNULL, timeout=30)
    subprocess.run(["afconvert", "-f", "WAVE", "-d", "LEI16@22050", "-c", "1", caf, wav], timeout=30)
    return wav

def aligned(n_exp, n_det, idx):
    if n_det == n_exp: return idx, "exact"
    if n_det < n_exp: return idx + (n_exp - n_det), "aligned"
    return idx, "extra"

def main():
    mode, out = sys.argv[1], sys.argv[2]
    limit = int(sys.argv[3]) if len(sys.argv) > 3 else None
    done = set()
    if os.path.exists(out):
        done = {l.split("\t")[0] for l in open(out, encoding="utf-8")}
    rows = sqlite3.connect(DB).execute("select lemma, bare, ipa from words where lang='ru' and ipa is not null order by id").fetchall()
    random.seed(7)
    if mode == "validate": random.shuffle(rows)
    tmp = os.path.join(tempfile.mkdtemp(), "x")
    n = 0
    with open(out, "a", encoding="utf-8") as f:
        for lemma, bare, ipa in rows:
            if " " in bare or "-" in bare or bare in done: continue
            n_exp, exp = expected_from_lemma(lemma)
            if exp is None or n_exp < 2: continue
            wav = render(bare, speech_ipa(ipa) if mode == "validate" else "-", tmp)
            try:
                n_det, idx, scores = detect(wav)
            except Exception:
                n_det, idx, scores = 0, -1, []
            got, how = aligned(n_exp, n_det, idx)
            tot = sum(scores) or 1
            margin = (sorted(scores)[-1] - sorted(scores)[-2]) / tot if len(scores) > 1 else 0
            f.write(f"{bare}\t{lemma}\t{n_exp}\t{exp}\t{n_det}\t{got}\t{how}\t{margin:.2f}\t{int(got == exp)}\n"); f.flush()
            n += 1
            if limit and n >= limit: break
    print("done", n)

if __name__ == "__main__":
    main()
