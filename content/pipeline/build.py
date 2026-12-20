"""Builds Shared/Resources/slovo.sqlite from content/words/*.json + OpenRussian data.

Run from the repo root:  python3 -I content/pipeline/build.py
"""
import json
import re
import sqlite3
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from openrussian import load, bare, ACUTE  # noqa: E402
from russian import translit, ipa_word, ipa_spans, WORD_RE  # noqa: E402
from extra_stress import EXTRA_STRESS  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
WORDS = ROOT / "content" / "words"
OUT = ROOT / "Shared" / "Resources" / "slovo.sqlite"
LEVELS = ["A1", "A2", "B1", "B2", "C1", "C2"]
TOPICS = {
    "daily", "food", "travel", "work", "home", "family", "emotions", "nature", "city", "health", "time",
    "study", "shopping", "sports", "music", "tech", "body", "clothes", "weather", "communication", "culture",
    "people", "animals", "numbers",
}
WIDGET_MAX_EXAMPLE = 60
LANGS = ["ru", "en", "de", "fr", "es", "it"]
ID_BLOCK = 100_000
ARTICLES = {"der", "die", "das", "le", "la", "les", "l'", "el", "los", "las", "il", "lo", "gli", "i", "un", "une", "to", "a", "an", "the", "sich", "se",
            "l", "d", "s", "m", "t", "j", "n", "qu"}  # elided l' d' s' ... after splitting on the apostrophe  # characters, first example is shown on the medium widget

problems: list[str] = []
ambiguous_choices: list[str] = []
weak_matches: list[str] = []  # examples that pass only through an `also` stem or a very short stem



# Levels in the word files are set by hand, batch by batch, and many very frequent words ended up B1 or B2
# (име́ть, frequency rank 14, was B1). A learner meets a word this frequent early, whatever its topic, so the
# frequency puts a ceiling on the level: top 1,000 at most A2, top 3,000 at most B1. Levels only go down.
LEVEL_CEILINGS = [(1000, "A2"), (3000, "B1")]
LEVEL_CHANGES: list[str] = []



def no_duplicate_keys(pairs: list, file_name: str) -> dict:
    """JSON keeps only the last of two equal keys, so a second "also" or "stress" silently replaced the first."""
    keys = [k for k, _ in pairs]
    for k in {k for k in keys if keys.count(k) > 1}:
        word = dict(pairs).get("w", "?")
        warn(f"{file_name}: {word}: key \"{k}\" appears twice; only the last one counts")
    return dict(pairs)

def capped_level(level: str, rank: int) -> str:
    if level not in LEVELS:
        return level
    for limit, ceiling in LEVEL_CEILINGS:
        if rank <= limit and LEVELS.index(level) > LEVELS.index(ceiling):
            return ceiling
    return level

def partner_accented(lem, index) -> list:
    """Aspect partners with stress marks, e.g. сказа́ть."""
    out = []
    for p in (lem or {}).get("partner") or []:
        partner = index.get((p.lower(), "verb"))
        out.append(partner["accented"] if partner else p)
    return out


def word_family(lem: dict, index: dict) -> set:
    """All bare forms of a lemma, its aspect partners and their reflexive (-ся) variants."""
    family = set(lem["_forms"])
    if lem["pos"] == "verb":
        for p in lem.get("partner") or []:
            partner = index.get((p.lower(), "verb"))
            if partner:
                family |= partner["_forms"]
        for base in (lem["bare"].lower(), *[p.lower() for p in lem.get("partner") or []]):
            refl = index.get((base + ("сь" if base.endswith(("а", "е", "и", "о", "у", "я")) else "ся"), "verb"))
            if refl:
                family |= refl["_forms"]
    return family


def warn(msg: str):
    problems.append(msg)


# Speech: the voice reads plain Russian text well (vowel reduction, consonants), but its IPA support is
# poor: measured on Milena, ə comes out as "и", ɤ turns into "и" after ш/ж/ч, final vowels get too long
# and pull the stress (груша, кушать, спасибо). So speech uses the plain text by default and sends IPA
# only where the voice can't know the stress:
#   - in sentences: forms with more than one stress in the dictionary (сло́ва/слова́, руки́/ру́ки…),
#     whose stress depends on context;
#   - words whose plain reading the voice measurably stresses wrong (native_stress.tsv, tools/speech).
NATIVE_FILE = Path(__file__).with_name("native_stress.tsv")
NATIVE = dict(
    l.rstrip("\n").split("\t")[:2] for l in NATIVE_FILE.read_text(encoding="utf-8").splitlines()
    if l and not l.startswith("#")
) if NATIVE_FILE.exists() else {}
NATIVE_WRONG = {w for w, v in NATIVE.items() if v == "wrong"}
# Homographs whose IPA reading was measured wrong while the voice's own base form is right.
SPEAK_PLAIN = {"случай"}  # IPA [ˈslutɕɪj]: the final ɪj gets so long the stress moves to it
speech_stats = {"word_ipa": 0, "word_plain": 0, "span_ipa": 0, "span_plain": 0}


def needs_speech_ipa(key: str, forms: dict) -> bool:
    key = key.lower()
    if key in NATIVE_WRONG:
        return True
    return len({o for o in (forms.get(key) or {}) if ACUTE in o}) > 1


# Proclitic prepositions the dictionary lists with a stress (при́); learners should see them unmarked.
UNSTRESSED = {"при"}


def accent_sentence(text: str, forms: dict, own_forms: set) -> str:
    """Adds stress marks to every word whose stress is known from OpenRussian forms."""

    def fix(m: re.Match) -> str:
        token = m.group(0)
        if ACUTE in token or "ё" in token.lower():
            return token
        key = token.lower()
        if key in UNSTRESSED:
            return token
        ranked = forms.get(key)
        extra = EXTRA_STRESS.get(key)
        if extra and (not ranked or not any(ACUTE in o for o in ranked)):
            ranked = {extra: 0}
        if not ranked:
            return token
        options = sorted(ranked, key=lambda o: ranked[o])
        marked = [o for o in options if ACUTE in o]
        if len(set(marked)) <= 1:
            pick = marked[0] if marked else options[0]
        else:
            # Several stress patterns. Prefer a clearly more frequent lemma; context-dependent
            # homographs (сто́ит / стои́т) are marked by hand in the source sentence.
            best, second = marked[0], marked[1]
            if ranked[best] * 3 <= ranked[second]:
                pick = best
            else:
                warn(f"ambiguous stress '{token}' in: {text} -> {[(o, ranked[o]) for o in marked]}")
                return token
            ambiguous_choices.append(f"{token} -> {pick} (vs {second})  | {text}")
        # Restore the original capitalisation.
        out, k = [], 0
        for ch in pick:
            if ch == ACUTE:
                out.append(ch)
                continue
            out.append(token[k] if k < len(token) else ch)
            k += 1
        return "".join(out)

    for pattern, replacement in CONTEXT_STRESS:
        text = re.sub(pattern, replacement, text)
    return WORD_RE.sub(fix, text)


# Homographs whose stress follows from the neighbouring word.
CONTEXT_STRESS = [
    # мало́ (short form of ма́лый) is rare; the adverb ма́ло is what learners meet.
    (r"\bмало\b", "ма\u0301ло"),
    (r"\bМало\b", "Ма\u0301ло"),
    # The dictionary only knows ко\u0301му (dative of ком, "lump"); the pronoun is кому\u0301.
    (r"\b([кК])ому\b(?!\u0301)", "\\1ому\u0301"),
    # по\u0301лка (shelf), not полк (regiment): по\u0301лке, по\u0301лку, по\u0301лки.
    (r"\b([пП])ол(?=к(?:е|у|и|ам|ах|ами)\b)", "\\1о\u0301л"),
    # на берегу\u0301 (locative); бе\u0301регу ("I keep") is rare for learners.
    (r"\bберегу\b(?!\u0301)", "берегу\u0301"),
    # Как дела\u0301? (how are things).
    (r"(?i)\b(как\s+)дела\b(?!\u0301)", "\\1дела\u0301"),
    # ле\u0301та (of summer), not the rare лета\u0301.
    (r"\b([лЛ])ета\b(?!\u0301)", "\\1е\u0301та"),
    # еду\u0301 (food) after an adjective or "за/на/про"; е\u0301ду ("I go") otherwise.
    (r"(?i)\b([а-яё]+(?:ую|юю)\s+|(?:за|на|про|вашу|мою|твою|нашу)\s+)еду\b(?!\u0301)", "\\1еду\u0301"),
    # в сре\u0301ду (on Wednesday); среду\u0301 ("environment") is rare.
    (r"\b([сС])реду\b(?!\u0301)", "\\1ре\u0301ду"),
    # в (этом/прошлом…) году\u0301 — locative.
    (r"(?i)\b(в\s+(?:[а-яё\u0301]+\s+)?)году\b(?!\u0301)", "\\1году\u0301"),
    # в лесу́ (locative) vs ле́су (partitive); са́мое (the most) vs the rare самое́.
    (r"\b([вВ]\s+)лесу(?!\u0301)\b", "\\1лесу\u0301"),
    (r"\b([вВ]\s+)саду(?!\u0301)\b", "\\1саду\u0301"),
    # до\u0301ма (at home) before punctuation; plural дома\u0301 is marked by hand.
    (r"\b([дД])ома(?=[.!?,])", "\\1о\u0301ма"),
    # с сы\u0301ром (cheese), па\u0301хнет/па\u0301хнут (smell) — the dictionary prefers rarer homographs.
    (r"\b([сС])ыром\b(?!\u0301)", "\\1ы\u0301ром"),
    (r"\b([пП])ахн(ет|ут)\b(?!\u0301)", "\\1а\u0301хн\\2"),
    # с дру\u0301гом (with a friend), not друго\u0301м (other).
    (r"(?i)\b(с\s+(?:[а-яё\u0301]+им\s+)?)другом\b(?!\u0301)", "\\1дру\u0301гом"),
    # (от/до/у/из/около…) мо\u0301ря — genitive singular.
    (r"(?i)\b((?:от|до|у|с|из|около|возле|берегу\u0301?)\s+)моря\b(?!\u0301)", "\\1мо\u0301ря"),
    # (шесть/с/до) утра\u0301 in time expressions.
    (r"\b([уУ])тра\b(?!\u0301)", "\\1тра\u0301"),
    (r"\b(по\s+)утрам\b(?!\u0301)", "\\1утра\u0301м"),
    # я\u0301йца (eggs); яйца\u0301 only as genitive singular after a preposition.
    (r"(?i)\b((?:из|без|для|от|у|до)\s+)яйца\b(?!\u0301)", "\\1яйца\u0301"),
    (r"\b([яЯ])йца\b(?!\u0301)", "\\1\u0301йца"),
    # ру\u0301ки / го\u0301ры (plural) by default; руки\u0301 / горы\u0301 (genitive) after a preposition.
    (r"(?i)\b((?:из|без|для|от|у|до|с|со|около|возле)\s+)руки\b(?!\u0301)", "\\1руки\u0301"),
    (r"(?i)\b((?:из|без|для|от|у|до|с|со|около|возле|склоне|вершине|вершины|вершину|подножия)\s+)горы\b(?!\u0301)", "\\1горы\u0301"),
    (r"\b([рР])уки\b(?!\u0301)", "\\1у\u0301ки"),
    (r"\b([гГ])оры\b(?!\u0301)", "\\1о\u0301ры"),
    (r"(?i)\b((?:из|без|для|от|у|до|с|со)\s+)ноги\b(?!\u0301)", "\\1ноги\u0301"),
    (r"\b([нН])оги\b(?!\u0301)", "\\1о\u0301ги"),
    # начался\u0301 (began); сне\u0301га (of snow).
    (r"\b([нН])ачался\b(?!\u0301)", "\\1ачался\u0301"),
    (r"\b([сС])нега\b(?!\u0301)", "\\1не\u0301га"),
    # го\u0301рода (of the city) by default; города\u0301 (cities) after a plural adjective/quantifier.
    (r"(?i)\b((?:[а-яё\u0301]+(?:ые|ие)|все|эти|многие|два|три|четыре)\s+)города\b(?!\u0301)", "\\1города\u0301"),
    (r"\b([гГ])орода\b(?!\u0301)", "\\1о\u0301рода"),
    # це\u0301ны (prices) by default; цены\u0301 after a genitive preposition.
    (r"(?i)\b((?:из|без|для|от|у|до|с|после|кроме)\s+)цены\b(?!\u0301)", "\\1цены\u0301"),
    (r"\b([цЦ])ены\b(?!\u0301)", "\\1е\u0301ны"),
    # добро\u0301 (Добро\u0301 пожаловать); воды\u0301 (genitive) by default.
    (r"\b([дД])обро\b(?!\u0301)", "\\1обро\u0301"),
    (r"\b([вВ])олна\b(?!\u0301)", "\\1олна\u0301"),
    # глаза\u0301 (eyes) by default; гла\u0301за after a genitive preposition.
    (r"(?i)\b((?:из|без|для|от|у|до|с|около)\s+)глаза\b(?!\u0301)", "\\1гла\u0301за"),
    (r"\b([гГ])лаза\b(?!\u0301)", "\\1лаза\u0301"),
    # земли\u0301 / души\u0301 (genitive singular) by default.
    (r"\b([зЗ])емли\b(?!\u0301)", "\\1емли\u0301"),
    (r"\b([дД])уши\b(?!\u0301)", "\\1уши\u0301"),
    # ви\u0301на (of wine) after an adjective or a container; вина\u0301 (guilt) otherwise is marked by hand.
    (r"(?i)\b((?:[а-яё\u0301]+(?:ого|его)|бокал|бутылка|бутылку|стакан)\s+)вина\b(?!\u0301)", "\\1ви\u0301на"),
    # ле\u0301са (of the forest) after genitive contexts.
    (r"(?i)\b((?:из|у|до|от|без|около|опушке|края|краю|середине|глубине)\s+)леса\b(?!\u0301)", "\\1ле\u0301са"),
    (r"\b([вВ])оды\b(?!\u0301)", "\\1оды\u0301"),
    # страны\u0301 (of the country) by default; стра\u0301ны (countries) after a plural adjective/quantifier.
    (r"(?i)\b((?:[а-яё\u0301]+(?:ые|ие)|все|эти|многие|разные|две|три)\s+)страны\b(?!\u0301)", "\\1стра\u0301ны"),
    (r"\b([сС])траны\b(?!\u0301)", "\\1траны\u0301"),
    # бо\u0301льно (it hurts); больно\u0301 (short form of "ill") is rare.
    (r"\b([бБ])ольно\b(?!\u0301)", "\\1о\u0301льно"),
    # Plural слова\u0301 after typical verbs/adjectives (учу новые слова\u0301).
    (r"(?i)\b((?:учу|учить|выучи|выучить|забыл|запомни|запиши|запоминаю|повторяю|знаю|новые|эти|все|мои|твои|свои|основные|простые|трудные|русские|добрые)\s+)слова\b(?!\u0301)", "\\1слова\u0301"),
    # и\u0301гры after a plural adjective (настольные и\u0301гры).
    (r"(?i)\b([а-яё\u0301]+(?:ые|ие)\s+)игры\b(?!\u0301)", "\\1и\u0301гры"),
    # Я мо\u0301ю (I wash) / мо\u0301ю посуду, not мою\u0301 (my).
    (r"\b([яЯ]\s+)мою\b(?!\u0301)", "\\1мо\u0301ю"),
    (r"\b([мМ])ою(?=\s+(?:посуду|руки|пол|голову|окна|машину)\b)", "\\1о\u0301ю"),
    # Sentence-initial imperatives: Спроси\u0301те, Попроси\u0301те.
    (r"(^|[.!?—,]\s+)(Спрос|Попрос|Заход|Проход|Выход|Сад|Звон|Пропуст|Принос|Подход|Опуст|Пуст)ите\b", "\\1\\2и\u0301те"),
    # нача\u0301ло (beginning) — the noun is what learners meet.
    (r"\b([нН])ачало\b(?!\u0301)", "\\1ача\u0301ло"),
    (r"\bсамое\b", "са\u0301мое"),
    (r"\bСамое\b", "Са\u0301мое"),
    (r"(?i)\b(сколько\s+)стоит", "\\1сто\u0301ит"),
    (r"(?i)\b(сколько\s+)стоят", "\\1сто\u0301ят"),
    (r"(?i)\b(сколько\s+[а-яё]+\s+)стоит", "\\1сто\u0301ит"),
    (r"(?i)\bстоит(?=\s+(\d|около|примерно|приблизительно|порядка|где-то|ровно|больше|меньше|дороже|дешевле|бесплатно|недёшево|почти|всего|только|целых|один|одна|два|две|три|четыр|пять|одиннадцат|двенадцат|тринадцат|двадцат|тридцат|сорок|девяност|двест|трист|полтор|шесть|семь|восемь|девять|десять|сто\b|двести|тысяч|миллион|дорого|дёшево|недорого|копейк|рубл|евро|доллар))", "сто\u0301ит"),
    (r"(?i)\bстоят(?=\s+(\d|один|два|три|пять|десять|сто\b|тысяч|дорого|дёшево|рубл|евро))", "сто\u0301ят"),
    # After два/три/четыре/оба/полтора the noun is genitive singular, whose stress differs from the nominative
    # plural for these words (три яйца́, not я́йца; два сло́ва, not слова́).
    *[(rf"(?i)\b((?:два|две|три|четыре|оба|обе|полтора)\s+){bare_form}\b(?!\u0301)", rf"\1{stressed}")
      for bare_form, stressed in [
          ("яйца", "яйца\u0301"), ("слова", "сло\u0301ва"), ("окна", "окна\u0301"), ("моря", "мо\u0301ря"),
          ("места", "ме\u0301ста"), ("дома", "до\u0301ма"), ("города", "го\u0301рода"), ("леса", "ле\u0301са"),
          ("берега", "бе\u0301рега"), ("глаза", "гла\u0301за"), ("раза", "ра\u0301за"), ("часа", "часа\u0301"),
          ("шага", "шага\u0301"), ("ряда", "ря\u0301да"), ("дела", "де\u0301ла"), ("тела", "те\u0301ла"),
          ("поезда", "по\u0301езда"), ("письма", "письма\u0301"), ("сердца", "се\u0301рдца"), ("цвета", "цве\u0301та"),
      ]],
    # After a preposition that takes the genitive, дома is "of the house": у до́ма, из до́ма, вокруг до́ма.
    (r"(?i)\b((?:у|от|до|из|без|для|вокруг|около|возле|напротив|мимо|после|среди|внутри)\s+)дома\b(?!\u0301)", "\\1до\u0301ма"),
    # "worth doing": стоит + infinitive (Этот фильм стоит посмотреть, Не стоит волноваться).
    (r"(?i)\bстоит(?=\s+[а-яё]+(?:ть|ти|чь)(?:ся|сь)?\b)", "сто\u0301ит"),
]


def main():
    lemmas, forms = load()
    index: dict[tuple[str, str], dict] = {}
    variants: dict[tuple[str, str], list] = {}  # homographs: засы́пать / засыпа́ть, спе́шить / спеши́ть
    for lem in lemmas:
        key = (lem["bare"].lower(), lem["pos"])
        if key not in index:
            index[key] = lem
        variants.setdefault(key, []).append(lem)
    globals()["VARIANTS"] = variants

    OUT.parent.mkdir(parents=True, exist_ok=True)
    if OUT.exists():
        OUT.unlink()
    db = sqlite3.connect(OUT)
    db.executescript(
        """
        CREATE TABLE words (
            id INTEGER PRIMARY KEY, lang TEXT NOT NULL, lemma TEXT NOT NULL, bare TEXT NOT NULL, pos TEXT NOT NULL,
            level TEXT NOT NULL, level_rank INTEGER NOT NULL, freq_rank INTEGER NOT NULL, topics TEXT NOT NULL,
            tr TEXT NOT NULL, en TEXT NOT NULL, translit TEXT NOT NULL, ipa TEXT,
            gender TEXT, aspect TEXT, partner TEXT, forms TEXT, essential INTEGER NOT NULL DEFAULT 0, emoji TEXT,
            speak_ipa TEXT  -- IPA sent to the voice; NULL = the voice reads the plain word (see needs_speech_ipa)
        );
        CREATE TABLE examples (
            id INTEGER PRIMARY KEY, word_id INTEGER NOT NULL REFERENCES words(id), ord INTEGER NOT NULL,
            text TEXT NOT NULL, translit TEXT NOT NULL, tr TEXT NOT NULL, en TEXT NOT NULL, ipa TEXT NOT NULL
        );
        CREATE INDEX examples_word ON examples(word_id, ord);
        CREATE INDEX words_lang ON words(lang);
        CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT);
        """
    )

    counter = [0]
    counts = {}
    for lang in LANGS:
        # Each language owns a fixed ID block (ru 1.., en 100001.., de 200001.., ...). Saved progress is keyed
        # by word ID, so new words in one language must never shift another language's IDs. Within a
        # language, only append: new batch files must sort after the old ones, and existing entries must not be
        # reordered, deleted or newly marked "skip" (all of these shift the IDs of later words).
        counter[0] = LANGS.index(lang) * ID_BLOCK
        entries = []
        # Sort batch files by their numeric prefix (100_ after 99_), never as text: text order would put 100_
        # between 10_ and 11_ and shift the IDs of every later word.
        def batch_key(p):
            m = re.match(r"(\d+)", p.name)
            return (int(m.group(1)) if m else 10**9, p.name)
        for path in sorted((WORDS / lang).glob("*.json"), key=batch_key):
            try:
                entries.extend(json.loads(path.read_text(encoding="utf-8").replace("{A}", ACUTE),
                                          object_pairs_hook=lambda pairs, name=path.name: no_duplicate_keys(pairs, name)))
            except json.JSONDecodeError as e:
                sys.exit(f"{lang}/{path.name}: {e}")
        entries = [e for e in entries if not e.get("skip")]
        if lang == "ru":
            build_russian(db, entries, lemmas, forms, index, counter)
        else:
            build_generic(db, lang, entries, counter)
        counts[lang] = len(entries)

    db.execute("INSERT INTO meta VALUES ('version', ?)", (str(sum(counts.values())),))
    db.commit()
    db.execute("VACUUM")
    db.close()
    print(f"{sum(counts.values())} words {counts} -> {OUT.relative_to(ROOT)} ({OUT.stat().st_size // 1024} KB)")
    report = ROOT / "content" / "build-report.txt"
    report.write_text("\n".join(["# problems", *problems, "", "# level lowered by frequency", *LEVEL_CHANGES,
                                  "", "# stress picked by frequency", *ambiguous_choices,
                                 "", "# examples matched only through `also` or a short stem (check by eye)", *weak_matches]),
                      encoding="utf-8")
    for p in problems:
        print("!", p)
    print(f"{len(problems)} problems, {len(ambiguous_choices)} frequency picks -> content/build-report.txt")
    s = speech_stats
    print(f"speech IPA: words {s['word_ipa']}/{s['word_ipa'] + s['word_plain']}, "
          f"sentence words {s['span_ipa']}/{s['span_ipa'] + s['span_plain']} (the rest read as plain text)")



def voice_would_guess(token_stressed: str, forms: dict) -> bool:
    """True when the stress we chose is also the clearly most frequent reading of the form (уже́, not у́же),
    so the voice, which follows frequency, says it the same way without help."""
    key = token_stressed.replace(ACUTE, "").lower()
    ranked = {o: r for o, r in (forms.get(key) or {}).items() if ACUTE in o}
    if len(ranked) < 2:
        return True
    order = sorted(ranked, key=ranked.get)
    return token_stressed.lower() == order[0] and ranked[order[0]] * 3 <= ranked[order[1]]


def speech_spans(stressed: str, forms: dict) -> list:
    """IPA spans of a sentence, kept only for words whose stress the voice can't know."""
    plain = stressed.replace(ACUTE, "")
    tokens = [m.group(0) for m in WORD_RE.finditer(stressed)]
    out = []
    for (s, l, ipa), tok in zip(ipa_spans(stressed), [t for t in tokens if ipa_word(t)]):
        key = plain[s:s + l]
        keep = key.lower() in NATIVE_WRONG or (needs_speech_ipa(key, forms) and not voice_would_guess(tok, forms))
        speech_stats["span_ipa" if keep else "span_plain"] += 1
        if keep:
            out.append([s, l, ipa])
    return out


def build_russian(db, entries, lemmas, forms, index, counter):
    seen = set()
    for e in entries:
        w, pos = e["w"], e["pos"]
        if (w, pos) in seen:
            warn(f"ru: duplicate {w} ({pos})")
            continue
        seen.add((w, pos))
        lem = index.get((w.lower(), pos))
        if e.get("stress"):
            # An explicit stress picks the matching homograph, so forms and aspect partner fit the meaning.
            wanted = e["stress"].replace("ё", "е")
            match = [v for v in VARIANTS.get((w.lower(), pos), []) if v["accented"].replace("ё", "е") == wanted]
            if match:
                lem = match[0]
        if lem is None and pos == "other":
            lem = next((index.get((w.lower(), p)) for p in ("adj", "noun", "verb") if index.get((w.lower(), p))), None)
        if lem and "partner" in e:
            # OpenRussian sometimes links an unrelated verb as the aspect partner (полага́ть "suppose" -> положи́ть,
            # распа́хивать -> распаха́ть "plough"); "partner": [...] in the entry replaces its list ([] = none).
            lem = {**lem, "partner": list(e["partner"])}
        lemma = e.get("stress") or (lem["accented"] if lem else w)
        own_forms = word_family(lem, index) if lem else {w.lower()}
        for extra in e.get("also", []):
            own_forms.add(extra.lower())  # irregular forms the dictionary doesn't list (старше)
            for p in ("verb", "noun", "adj", "other"):
                if index.get((extra, p)):
                    own_forms |= word_family(index[(extra, p)], index)
        own_forms.add(bare(lemma).lower())
        if lem is None and not e.get("stress"):   # multi-word phrases carry their own stress
            warn(f"ru: not in OpenRussian: {w} ({pos})")
        check_common(e, "ru")
        if ACUTE not in lemma and "ё" not in lemma and sum(c in "аеиоуыэюя" for c in lemma.lower()) > 1:
            warn(f"ru: {w}: lemma has no stress mark")
        forms_json = None
        if lem:
            payload = {k: lem[k] for k in ("conj", "decl", "short", "comparative") if lem.get(k)}
            forms_json = json.dumps(payload, ensure_ascii=False) if payload else None
        # A word on its own: the voice's dictionary knows the base form of nearly every word, so IPA only when
        # its reading was measured wrong, or for a true homograph (two dictionary lemmas or stress patterns:
        # за́мок/замо́к, па́хнуть/пахну́ть) unless the voice was measured clearly right on it.
        key = bare(lemma).lower()
        verdict = "right" if key in SPEAK_PLAIN else NATIVE.get(key, "unsure")
        homograph = len(VARIANTS.get((w.lower(), pos), [])) > 1 or needs_speech_ipa(key, forms)
        speak_ipa = ipa_word(lemma) if (
            " " not in w and (verdict == "wrong" or (homograph and verdict != "right"))
        ) else None
        speech_stats["word_ipa" if speak_ipa else "word_plain"] += 1
        counter[0] += 1
        wid = counter[0]
        level = capped_level(e["lvl"], lem["rank"] if lem else 99999)
        if level != e["lvl"]:
            LEVEL_CHANGES.append(f"{bare(lemma)}: {e['lvl']} -> {level} (frequency rank {lem['rank']})")
        db.execute(
            "INSERT INTO words VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)",
            (
                wid, "ru", lemma, bare(lemma), pos, level, LEVELS.index(level) if level in LEVELS else 9,
                lem["rank"] if lem else 99999, ",".join(e["t"]), e["tr"], e["en"], translit(lemma), ipa_word(lemma),
                (lem or {}).get("gender") or None, (lem or {}).get("aspect") or None,
                ",".join(partner_accented(lem, index)) or None, forms_json, 1 if e.get("essential") else 0, e.get("e"),
                speak_ipa,
            ),
        )
        for k, (ru, tr, en) in enumerate(e["ex"]):
            if (not lem or e.get("stress")) and ACUTE in lemma and " " not in lemma:
                # Words outside the dictionary: carry the lemma's stress into the examples.
                b = bare(lemma)
                ru = re.sub(rf"(?<![а-яё\u0301-]){re.escape(b)}(?![а-яё\u0301-])", lambda m: lemma if m.group(0).islower() else lemma[0].upper() + lemma[1:], ru, flags=re.I)
            stressed = accent_sentence(ru, forms, own_forms)
            tokens = {bare(t.group(0)).lower() for t in WORD_RE.finditer(stressed)}
            # Hyphenated words (кто-то, из-за) and phrases (Дед Мороз) are split by WORD_RE, so match them in the
            # plain text.
            plain = bare(stressed).lower()
            if not tokens & own_forms and not any(("-" in f or " " in f) and re.search(rf"(?<![а-яё]){re.escape(f)}(?![а-яё])", plain) for f in own_forms):
                warn(f"ru: {w}: example {k + 1} has no form of the word: {ru}")
            if k == 0 and len(ru) > WIDGET_MAX_EXAMPLE:
                warn(f"ru: {w}: widget example too long ({len(ru)}): {ru}")
            db.execute(
                "INSERT INTO examples (word_id, ord, text, translit, tr, en, ipa) VALUES (?,?,?,?,?,?,?)",
                (wid, k, stressed, translit(stressed), tr, en, json.dumps(speech_spans(stressed, forms), ensure_ascii=False)),
            )


def check_common(e, lang):
    w = e["w"]
    if e["lvl"] not in LEVELS:
        warn(f"{lang}: {w}: bad level {e['lvl']}")
    bad = set(e["t"]) - TOPICS
    if bad:
        warn(f"{lang}: {w}: unknown topics {bad}")
    if len(e["ex"]) < 2:
        warn(f"{lang}: {w}: fewer than 2 examples")
    for ex in e["ex"]:
        if len(ex) != 3 or not all(isinstance(x, str) and x.strip() for x in ex):
            warn(f"{lang}: {w}: malformed example {ex}")


def build_generic(db, lang, entries, counter):
    """Latin-script languages: no stress marks, no transliteration, no IPA."""
    seen = set()
    for rank, e in enumerate(entries):
        w, pos = e["w"], e["pos"]
        if (w.lower(), pos) in seen:
            warn(f"{lang}: duplicate {w} ({pos})")
            continue
        seen.add((w.lower(), pos))
        check_common(e, lang)
        core = [t for t in re.split(r"[\s'’]+", w.lower()) if t and t not in ARTICLES]
        core_stems = [t[: max(3, min(len(t), 4))] for t in core]
        stems = core_stems + [a.lower()[:4] for a in e.get("also", [])]
        counter[0] += 1
        wid = counter[0]
        db.execute(
            "INSERT INTO words VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)",
            (
                wid, lang, w, " ".join(core) or w, pos, e["lvl"], LEVELS.index(e["lvl"]) if e["lvl"] in LEVELS else 9,
                rank, ",".join(e["t"]), e["tr"], e["en"], "", None, e.get("gender"), None, None, None,
                1 if e.get("essential") else 0, e.get("e"), None,
            ),
        )
        for k, (text, tr, en) in enumerate(e["ex"]):
            low = text.lower()
            if stems and not any(s in low for s in stems):
                warn(f"{lang}: {w}: example {k + 1} may not contain the word: {text}")
            elif not any(len(s) >= 3 and s in low for s in core_stems):
                weak_matches.append(f"{lang}: {w} [{', '.join(stems)}] ex {k + 1}: {text}")
            if k == 0 and len(text) > WIDGET_MAX_EXAMPLE:
                warn(f"{lang}: {w}: widget example too long ({len(text)}): {text}")
            db.execute(
                "INSERT INTO examples (word_id, ord, text, translit, tr, en, ipa) VALUES (?,?,?,?,?,?,?)",
                (wid, k, text, "", tr, en, "[]"),
            )


if __name__ == "__main__":
    main()
