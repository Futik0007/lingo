import json, sys, glob
sys.path.insert(0, "content/pipeline")
from openrussian import load, bare
lemmas, forms = load()
have = set()
for f in glob.glob("content/words/ru/*.json"):
    for e in json.load(open(f)):
        have.add(bare(e["w"].replace("{A}","")).lower().replace("ё","е"))
for pos in ["noun","verb","adj","other"]:
    items = [l for l in lemmas if l["pos"]==pos and l["bare"].lower().replace("ё","е") not in have]
    print(pos, " | ".join(f'{l["bare"]}={",".join(l["en"][:1])}' for l in items[:110]))
    print()
print("=== verbs not covered via partner ===")
def n(s): return s.lower().replace("ё","е")
items=[l for l in lemmas if l["pos"]=="verb" and n(l["bare"]) not in have and not any(n(p) in have for p in l["partner"]) and not (n(l["bare"]).endswith("ся") and n(l["bare"])[:-2] in have)]
print(" | ".join(f'{l["bare"]}={",".join(l["en"][:1])}' for l in items[:120]))
