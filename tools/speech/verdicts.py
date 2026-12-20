"""Turns a native stress run into content/pipeline/native_stress_wrong.txt.
A word goes on the list only when both measurements are confident:
  1. the voice's plain reading clearly stresses another syllable than the dictionary
     (all syllables found, winner ahead by >= MARGIN), and
  2. the same word rendered with our IPA is clearly stressed on the dictionary syllable,
     so the detector works on this word and IPA really fixes it.
usage: python3 -I verdicts.py native.tsv"""
import sys, os, sqlite3, subprocess, tempfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from stress import detect
from stresscheck import render, speech_ipa, aligned

MARGIN = 0.15
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "../../content/pipeline/native_stress.tsv")
db = sqlite3.connect(os.path.join(HERE, "../../Shared/Resources/slovo.sqlite"))
ipa_of = dict(db.execute("select bare, ipa from words where lang='ru' and ipa is not null"))
tmp = os.path.join(tempfile.mkdtemp(), "v")

rows = [l.rstrip("\n").split("\t") for l in open(sys.argv[1], encoding="utf-8")]
candidates = [r for r in rows if r[6] == "exact" and float(r[7]) >= MARGIN and r[8] == "0"]
confirmed, rejected = [], []
for bare, lemma, n_exp, exp, n_det, got, how, margin, ok in candidates:
    wav = render(bare, speech_ipa(ipa_of[bare]), tmp)
    n2, idx2, sc = detect(wav)
    got2, how2 = aligned(int(n_exp), n2, idx2)
    tot = sum(sc) or 1
    m2 = (sorted(sc)[-1] - sorted(sc)[-2]) / tot if len(sc) > 1 else 0
    (confirmed if how2 == "exact" and m2 >= MARGIN and got2 == int(exp) else rejected).append((bare, lemma, int(got) + 1))
wrong = {b for b, _, _ in confirmed}
with open(OUT, "w", encoding="utf-8") as f:
    f.write("# How the Mac's Milena voice stresses each word when reading plain text (tools/speech).\n"
            "# right = clearly on the dictionary syllable; wrong = clearly elsewhere AND our IPA clearly fixes it;\n"
            "# unsure = the detector can't tell (final-syllable lengthening, missed weak syllables).\n"
            "# Regenerate: stresscheck.py native native.tsv, then verdicts.py native.tsv\n")
    for bare, lemma, n_exp, exp, n_det, got, how, margin, ok in sorted(rows):
        if bare in wrong: v = "wrong"
        elif how == "exact" and float(margin) >= MARGIN and ok == "1": v = "right"
        else: v = "unsure"
        f.write(f"{bare}\t{v}\n")
print(f"{len(rows)} words measured, {len(candidates)} clear mismatches, {len(confirmed)} confirmed by IPA, {len(rejected)} not confirmed")
