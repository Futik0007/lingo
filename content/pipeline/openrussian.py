"""Reads the OpenRussian CSV dumps (content/raw) into clean lemma records.

The CSVs mark stress with an apostrophe after the stressed vowel (говори'ть).
We convert that to a combining acute accent (U+0301): говори́ть.
"""
import csv
import re
import sys
from pathlib import Path

csv.field_size_limit(sys.maxsize)

ROOT = Path(__file__).resolve().parents[1]
RAW = ROOT / "raw"
ACUTE = "́"
LATIN_ACCENTED = {"á": "а", "é": "е", "ó": "о", "ý": "у", "Á": "А", "É": "Е", "Ó": "О"}
VOWELS = "аеёиоуыэюяАЕЁИОУЫЭЮЯ"


def accent(text: str) -> str:
    """говори'ть -> говори́ть. Leaves text without apostrophes unchanged."""
    if not text:
        return ""
    text = text.strip().replace("’", "'")
    # A few rows use precomposed Latin letters (скачáть) instead of Cyrillic + combining acute.
    for latin, cyr in LATIN_ACCENTED.items():
        text = text.replace(latin, cyr + ACUTE)
    out = []
    for ch in text:
        if ch == "'" and out and out[-1] in VOWELS:
            out.append(ACUTE)
        elif ch == "'":
            continue
        else:
            out.append(ch)
    return "".join(out)


def bare(text: str) -> str:
    return text.replace(ACUTE, "").replace("'", "").strip()


def clean_gloss(text: str) -> list[str]:
    """Split an English gloss list and drop obvious junk (non-Latin words like 'gapirish' stay rare)."""
    if not text:
        return []
    parts = re.split(r"[;,]", text)
    seen, out = set(), []
    for p in parts:
        p = re.sub(r"\s+", " ", p).strip(" .*/")
        if not p or p.lower() in seen:
            continue
        seen.add(p.lower())
        out.append(p)
    return out


def read(name: str):
    with open(RAW / f"{name}.csv", newline="", encoding="utf-8") as f:
        yield from csv.DictReader(f, delimiter="\t")


def first_form(value: str) -> str:
    """Some cells hold alternatives: 'ра'за, ра'зу'. Keep the first, accented."""
    return accent(value.split(",")[0].strip()) if value else ""


NOUN_CASES = ["nom", "gen", "dat", "acc", "inst", "prep"]

# OpenRussian stresses the secondary-imperfective suffix -ыва-/-ива- in a few verbs (поддержива'ть,
# указыва'ть). That suffix is never stressed: the stress sits on the vowel before it (подде́рживать,
# ука́зывать). Found because the voice's own reading disagreed (tools/speech). Not for открыва́ть-type
# verbs, where -ва- follows the root (от-кры-ва́ть) and the dictionary is right.
SUFFIX_STRESS_FIX = {"поддерживать", "указывать"}


def fix_suffix_stress(cell: str) -> str:
    return re.sub(r"([аеёиоуыэюя])([^аеёиоуыэюя']*)([ыи]ва)'", r"\1'\2\3", cell)


def load():
    """Returns (lemmas, forms).

    lemmas: list of dicts in rank order per POS.
    forms: bare form -> {accented form: best (lowest) frequency rank of a lemma that has it}.
    """
    lemmas = []
    forms: dict[str, dict[str, int]] = {}

    def add_form(cell: str, owner: dict):
        for alt in (cell or "").split(","):
            a = accent(alt.strip())
            b = bare(a).lower()
            if not b:
                continue
            slot = forms.setdefault(b, {})
            slot[a.lower()] = min(slot.get(a.lower(), 1 << 30), owner["rank"])
            owner["_forms"].add(b)

    for rank, r in enumerate(read("verbs")):
        if r["bare"].strip() in SUFFIX_STRESS_FIX:
            r = {k: fix_suffix_stress(v) if isinstance(v, str) else v for k, v in r.items()}
        lem = {
            "pos": "verb", "rank": rank, "bare": r["bare"].strip(), "accented": accent(r["accented"]) or r["bare"],
            "en": clean_gloss(r["translations_en"]), "aspect": r.get("aspect") or "",
            "partner": [p.strip() for p in (r.get("partner") or "").split(";") if p.strip()],
            "conj": {
                "imperative": [first_form(r["imperative_sg"]), first_form(r["imperative_pl"])],
                "past": [first_form(r[k]) for k in ("past_m", "past_f", "past_n", "past_pl")],
                "present": [first_form(r[f"presfut_{k}"]) for k in ("sg1", "sg2", "sg3", "pl1", "pl2", "pl3")],
            },
            "_forms": set(),
        }
        add_form(r["accented"] or r["bare"], lem)
        for k, v in r.items():
            if k.startswith(("imperative_", "past_", "presfut_")):
                add_form(v, lem)
        lemmas.append(lem)

    for rank, r in enumerate(read("nouns")):
        lem = {
            "pos": "noun", "rank": rank, "bare": r["bare"].strip(), "accented": accent(r["accented"]) or r["bare"],
            "en": clean_gloss(r["translations_en"]), "gender": r.get("gender") or "",
            "animate": r.get("animate") == "1", "indeclinable": r.get("indeclinable") == "1",
            "decl": {
                "sg": [first_form(r.get(f"sg_{c}", "")) for c in NOUN_CASES],
                "pl": [first_form(r.get(f"pl_{c}", "")) for c in NOUN_CASES],
            },
            "_forms": set(),
        }
        add_form(r["accented"] or r["bare"], lem)
        for k, v in r.items():
            if k.startswith(("sg_", "pl_")):
                add_form(v, lem)
        lemmas.append(lem)

    for rank, r in enumerate(read("adjectives")):
        lem = {
            "pos": "adj", "rank": rank, "bare": r["bare"].strip(), "accented": accent(r["accented"]) or r["bare"],
            "en": clean_gloss(r["translations_en"]),
            "short": [first_form(r.get(k, "")) for k in ("short_m", "short_f", "short_n", "short_pl")],
            "comparative": first_form(r.get("comparative", "")),
            "decl": {g: [first_form(r.get(f"decl_{g}_{c}", "")) for c in NOUN_CASES] for g in ("m", "f", "n", "pl")},
            "_forms": set(),
        }
        add_form(r["accented"] or r["bare"], lem)
        for k, v in r.items():
            if k.startswith(("decl_", "short_", "comparative", "superlative")):
                add_form(v, lem)
        lemmas.append(lem)

    for rank, r in enumerate(read("others")):
        lem = {
            "pos": "other", "rank": rank, "bare": r["bare"].strip(), "accented": accent(r["accented"]) or r["bare"],
            "en": clean_gloss(r["translations_en"]), "_forms": set(),
        }
        add_form(r["accented"] or r["bare"], lem)
        lemmas.append(lem)

    apply_closed_class(forms)
    return lemmas, forms


# OpenRussian lists pronouns, determiners and numerals ("others") with their base form only, so their case forms
# either got no stress or the stress of an unrelated rare word (нашей -> наше́й from a rare verb form). These are
# the case forms with their one correct stress; they replace whatever the dictionary had. Forms that are also a
# different everyday word keep both readings and are listed in CLOSED_CLASS_SHARED (мою: мою́ "my" / мо́ю "I wash").
CLOSED_CLASS = """
на́ша на́ше на́ши на́шу на́шего на́шему на́шем на́шей на́ших на́шим на́шими
ва́ша ва́ше ва́ши ва́шу ва́шего ва́шему ва́шем ва́шей ва́ших ва́шим ва́шими
моя́ моё мои́ мою́ моего́ моему́ моём мое́й мои́х мои́м мои́ми
твоя́ твоё твои́ твою́ твоего́ твоему́ твоём твое́й твои́х твои́м твои́ми
своя́ своё свои́ свою́ своего́ своему́ своём свое́й свои́х свои́м свои́ми
одна́ одно́ одни́ одну́ одного́ одному́ одно́м одно́й одни́х одни́м одни́ми
сама́ само́ са́ми саму́ самого́ самому́ само́м сами́х
вся́ всё всю́ всего́ всему́ все́м все́х все́ми
э́та э́то э́ти э́ту э́того э́тому э́том э́той э́тих э́тим э́тими
та́ то́ те́ ту́ того́ тому́ то́м то́й те́х те́м те́ми
чья́ чьё чьи́ чью́ чьего́ чьему́ чьём чье́й чьи́х чьи́м чьи́ми
кого́ кому́ ке́м ко́м чего́ чему́ че́м чём
его́ ему́ и́м нём её е́й не́й и́х и́ми ни́х ни́м ни́ми него́ нему́ нею́ е́ю
меня́ мне́ мно́й мно́ю тебя́ тебе́ тобо́й тобо́ю себя́ себе́ собо́й собо́ю на́с на́м на́ми ва́с ва́м ва́ми
како́й кака́я како́е каки́е каку́ю како́го како́му како́м како́й каки́х каки́м каки́ми
тако́й така́я тако́е таки́е таку́ю тако́го тако́му тако́м таки́х таки́м таки́ми
дву́х дву́м двумя́ трёх трём тремя́ четырёх четырём четырьмя́
пяти́ шести́ семи́ восьми́ девяти́ десяти́ пятью́ шестью́ семью́ восемью́ девятью́ десятью́
""".split()
# Forms that are also another common word: the closed-class reading is added, the other reading stays.
CLOSED_CLASS_SHARED = {"мою́", "то́м", "семью́", "е́й", "е́ю"}


# Forms shared by an everyday word and a word that is frequent mostly in old literature or military texts (the
# frequency source): the everyday reading wins when a sentence gives no other clue. полка́ is the genitive of полк
# "regiment"; a learner's sentence means по́лка "shelf".
EVERYDAY_READING = [
    "по́лка", "по́лки", "по́лку", "по́лке",     # not полка́, полк "regiment"
    "пода́ть",                                  # not по́дать "tax" (archaic)
    "ме́тод", "ме́тода", "ме́тоду", "ме́тодом", "ме́тоде", "ме́тоды", "ме́тодов", "ме́тодам", "ме́тодами",
    "ме́тодах",                                 # not the old мето́д
    "войны́",                                   # genitive singular (во время войны́); the plural во́йны is rare here
]


def apply_closed_class(forms: dict) -> None:
    for accented in EVERYDAY_READING:
        forms.setdefault(bare(accented).lower(), {})[accented] = 0
    for accented in CLOSED_CLASS:
        b = bare(accented).lower()
        if accented in CLOSED_CLASS_SHARED:
            forms.setdefault(b, {})[accented] = 0
        else:
            forms[b] = {accented: 0}


if __name__ == "__main__":
    lemmas, forms = load()
    by_pos = {}
    for l in lemmas:
        by_pos.setdefault(l["pos"], []).append(l)
    for pos, items in by_pos.items():
        print(pos, len(items), [f'{i["accented"]}={",".join(i["en"][:2])}' for i in items[:12]])
    print("forms:", len(forms), "ambiguous:", sum(1 for v in forms.values() if len(v) > 1))
    for w in ["замок", "отправляю", "смеются", "улице", "громко", "дети", "каждое", "утро", "сообщения"]:
        print(w, forms.get(w))
