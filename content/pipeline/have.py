"""Usage: have.py word1 word2 ... — shows existing entries whose w or en gloss contains each term."""
import json, glob, sys, re
entries=[]
for f in sorted(glob.glob("content/words/*/*.json")):
    lang=f.split("/")[2]
    for e in json.load(open(f)):
        entries.append((lang,e))
for term in sys.argv[1:]:
    rx=re.compile(r"\b"+re.escape(term), re.I)
    hits=[f'{l}:{e["w"]}' for l,e in entries if rx.search(e["en"]) or rx.search(e["w"].replace("{A}",""))]
    print(f"{term:12} {' '.join(hits)}")
