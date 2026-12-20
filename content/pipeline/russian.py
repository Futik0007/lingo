"""Russian text helpers: transliteration and rule-based IPA from stressed spelling.

Stress is a combining acute (U+0301) after the stressed vowel, or the letter ё.
IPA is produced only for words whose stress is known (marked, ё, or single vowel);
otherwise None, and the app lets the voice read the word as it likes.
"""
import re

ACUTE = "́"
VOWELS = set("аеёиоуыэюя")
IOTATED = {"е": "e", "ё": "o", "ю": "u", "я": "a"}
SOFTENERS = set("еёиюяь")
ALWAYS_HARD = set("жшц")
ALWAYS_SOFT = set("чщй")
WORD_RE = re.compile(r"[А-Яа-яЁё́]+(?:-[А-Яа-яЁё́]+)*")

# ---------------------------------------------------------------- transliteration

TRANSLIT = {
    "а": "a", "б": "b", "в": "v", "г": "g", "д": "d", "ж": "zh", "з": "z", "и": "i", "й": "y",
    "к": "k", "л": "l", "м": "m", "н": "n", "о": "o", "п": "p", "р": "r", "с": "s", "т": "t",
    "у": "u", "ф": "f", "х": "kh", "ц": "ts", "ч": "ch", "ш": "sh", "щ": "shch", "ъ": "", "ы": "y",
    "ь": "'", "э": "e", "ю": "yu", "я": "ya", "ё": "yo",
}


def translit(text: str) -> str:
    """BGN/PCGN-style romanisation, matching the reference app: отправлять -> otpravlyat'."""
    text = text.replace(ACUTE, "")
    out = []
    prev = ""
    for ch in text:
        low = ch.lower()
        if low == "е":
            r = "ye" if (prev == "" or not prev.isalpha() or prev.lower() in VOWELS or prev.lower() in "ъь") else "e"
        elif low in TRANSLIT:
            r = TRANSLIT[low]
        else:
            r = ch
        if ch != low and r:
            r = r[0].upper() + r[1:]
        out.append(r)
        prev = ch
    return "".join(out)


# ---------------------------------------------------------------- IPA

CONS = {
    "б": "b", "в": "v", "г": "ɡ", "д": "d", "ж": "ʐ", "з": "z", "к": "k", "л": "l", "м": "m",
    "н": "n", "п": "p", "р": "r", "с": "s", "т": "t", "ф": "f", "х": "x", "ц": "t͡s", "ч": "t͡ɕ",
    "ш": "ʂ", "щ": "ɕː", "й": "j",
}
VOICED_TO_VOICELESS = {"b": "p", "v": "f", "ɡ": "k", "d": "t", "z": "s", "ʐ": "ʂ"}
VOICELESS_TO_VOICED = {v: k for k, v in VOICED_TO_VOICELESS.items()}
OBSTRUENTS = set(VOICED_TO_VOICELESS) | set(VOICELESS_TO_VOICED) | {"x", "t͡s", "t͡ɕ", "ɕː"}
VOICELESS = set(VOICELESS_TO_VOICED) | {"x", "t͡s", "t͡ɕ", "ɕː"}

# Words where -ого/-его keeps a real г.
OGO_EXCEPTIONS = {"много", "немного", "дорого", "строго", "убого", "наго", "полого", "отлого"}
SPECIAL = {
    "что": "ʂto", "чтобы": "ˈʂtobɨ", "ничто": "nʲɪˈʂto", "конечно": "kɐˈnʲeʂnə", "скучно": "ˈskuʂnə",
    "сегодня": "sʲɪˈvodʲnʲə", "его": "jɪˈvo", "здравствуйте": "ˈzdrastvʊjtʲe", "здравствуй": "ˈzdrastvʊj",
    "солнце": "ˈsont͡sə", "чувство": "ˈt͡ɕustvə", "лестница": "ˈlʲesʲnʲɪt͡sə", "праздник": "ˈpraznʲɪk",
    "сердце": "ˈsʲert͡sə", "поздно": "ˈpoznə", "честно": "ˈt͡ɕesnə", "грустно": "ˈɡrusnə",
    "счастье": "ˈɕːasʲtʲjə", "счастлив": "ˈɕːaslʲɪf", "счастливый": "ɕːɪsˈlʲivɨj", "что-то": "ˈʂtotə",
    "хорошо": "xərɐˈʂo", "кофе": "ˈkofɛ",
}


def stress_index(word: str):
    """Index (in the accent-free word) of the stressed vowel, or None if unknown."""
    plain, idx = [], None
    for ch in word:
        if ch == ACUTE:
            idx = len(plain) - 1
        else:
            plain.append(ch)
    s = "".join(plain)
    if idx is None and "ё" in s:
        idx = s.index("ё")
    vowel_positions = [i for i, c in enumerate(s) if c in VOWELS]
    if idx is None and len(vowel_positions) == 1:
        idx = vowel_positions[0]
    if not vowel_positions:
        return s, -1  # no vowels (e.g. "в", "с"): no stress needed
    return s, idx


def ipa_word(word: str):
    """IPA for one Russian word with known stress, else None."""
    low = word.lower()
    s, sidx = stress_index(low)
    if s in SPECIAL:
        return SPECIAL[s]
    if "-" in s:
        # по-ру́сски, что-нибудь: unstressed clitic parts read as reduced syllables.
        parts = []
        for p in re.split(r"-", low):
            sub = ipa_word(p)
            if sub is None and sum(c in VOWELS for c in p.replace(ACUTE, "")) <= 1:
                sub = {"по": "pə", "кое": "kəjɪ"}.get(p.replace(ACUTE, ""))
            if sub is None:
                return None
            parts.append(sub)
        return "".join(parts)
    # Monosyllables (and vowel-less prepositions) are left to the voice: stress can't be wrong,
    # and clitics like не/на/по must stay reduced.
    if sum(c in VOWELS for c in s) <= 1:
        return None
    if sidx is None:
        return None

    # Spelling-level rewrites (keep indices: rewrite to same length where possible).
    if s.endswith(("ого", "его")) and s not in OGO_EXCEPTIONS and sidx != len(s) - 2:
        s = s[:-2] + "в" + s[-1:]
    elif s.endswith(("ого", "его")) and s not in OGO_EXCEPTIONS and sidx == len(s) - 1:
        s = s[:-2] + "в" + s[-1:]
    s = s.replace("ться", "цца").replace("тся", "цца") if s.endswith(("ться", "тся")) else s

    phones = []  # list of (phone, is_vowel, stressed)
    i = 0
    n = len(s)
    while i < n:
        c = s[i]
        prev = s[i - 1] if i > 0 else ""
        nxt = s[i + 1] if i + 1 < n else ""
        if c in "ъь":
            i += 1
            continue
        if c in VOWELS:
            stressed = i == sidx
            after_cons = prev and prev not in VOWELS and prev not in "ъь"
            iot = c in IOTATED and not after_cons
            if iot:
                phones.append(("j", False, False))
            prev_hard = prev in ALWAYS_HARD
            soft_ctx = (c in "еёюяи" and not prev_hard) or iot
            if stressed:
                v = {"а": "a", "о": "o", "у": "u", "ы": "ɨ", "э": "e", "и": "i", "е": "e", "ё": "o", "ю": "u", "я": "a"}[c]
                if c == "и" and prev_hard:
                    v = "ɨ"
                if c == "е" and prev_hard:
                    v = "ɛ"
            else:
                pre_stress = sidx is not None and i == _prev_vowel_before(s, sidx)
                word_initial = i == 0
                final = i == n - 1
                if c in "ую":
                    v = "ʊ"
                elif c == "ы" or (c == "и" and prev_hard) or (c == "е" and prev_hard):
                    v = "ɨ"
                elif c in "ао" and not (prev in ALWAYS_SOFT):
                    v = "ɐ" if (pre_stress or word_initial) else "ə"
                elif c == "я" and final:
                    v = "ə"
                elif c in "еяэиао":
                    v = "ɪ"
                else:
                    v = "ə"
            phones.append((v, True, stressed))
            i += 1
            continue
        if c in CONS:
            p = CONS[c]
            if c in ("с", "з") and nxt == "ч":  # сч/зч -> щ
                phones.append(("ɕː", False, False))
                i += 2
                continue
            soft = (nxt in SOFTENERS and c not in ALWAYS_HARD) or c in ALWAYS_SOFT
            if c == "л" and not soft:
                p = "ɫ"
            elif soft and c not in ALWAYS_SOFT:
                p = p + "ʲ"
            phones.append((p, False, False))
            i += 1
            continue
        i += 1  # anything else

    # Voicing assimilation (right to left) and final devoicing.
    out = [list(p) for p in phones]
    for k in range(len(out) - 1, -1, -1):
        ph, is_v, _ = out[k]
        if is_v:
            continue
        base = ph.replace("ʲ", "")
        soft = ph.endswith("ʲ")
        nxt_ph = out[k + 1][0].replace("ʲ", "") if k + 1 < len(out) else None
        if nxt_ph is None:
            if base in VOICED_TO_VOICELESS:
                base = VOICED_TO_VOICELESS[base]
        elif nxt_ph in VOICELESS and base in VOICED_TO_VOICELESS:
            base = VOICED_TO_VOICELESS[base]
        elif nxt_ph in VOICED_TO_VOICELESS and nxt_ph != "v" and base in VOICELESS_TO_VOICED:
            base = VOICELESS_TO_VOICED[base]
        out[k][0] = base + ("ʲ" if soft else "")

    # Collapse doubled consonants, then place the stress mark before the stressed syllable's onset.
    collapsed = []
    for ph in out:
        if collapsed and not ph[1] and not collapsed[-1][1] and collapsed[-1][0] == ph[0]:
            continue
        collapsed.append(ph)
    result = []
    for k, (ph, is_v, stressed) in enumerate(collapsed):
        if stressed and _vowel_count(collapsed) > 1:
            # Put the mark before the whole consonant cluster when the word starts with it,
            # otherwise before the last consonant (the usual syllable onset).
            onset = 0
            j = len(result) - 1
            while j >= 0 and not result[j][1]:
                onset += 1
                j -= 1
            if j >= 0:
                onset = min(onset, 1)
            result.insert(len(result) - onset, ("ˈ", False, False))
        result.append((ph, is_v, stressed))
    return "".join(p for p, _, _ in result)


def _prev_vowel_before(s: str, sidx: int):
    for j in range(sidx - 1, -1, -1):
        if s[j] in VOWELS:
            return j
    return -1


def _vowel_count(phones) -> int:
    return sum(1 for p in phones if p[1])


def ipa_spans(text: str):
    """IPA for each word of a (stressed) sentence, as [start, length, ipa] over the accent-free text."""
    spans = []
    plain_offset = 0
    pos = 0
    plain_text = text.replace(ACUTE, "")
    for m in WORD_RE.finditer(text):
        token = m.group(0)
        start_plain = len(text[: m.start()].replace(ACUTE, ""))
        length = len(token.replace(ACUTE, ""))
        ipa = ipa_word(token)
        if ipa:
            spans.append([start_plain, length, ipa])
    assert all(plain_text[s : s + l] for s, l, _ in spans)
    return spans


if __name__ == "__main__":
    tests = ["за́мок", "замо́к", "отправля́ть", "смея́ться", "приезжа́ть", "молоко́", "вре́мя", "сего́дня", "хорошо́",
             "де́ти", "гро́мко", "у́лице", "ка́ждое", "у́тро", "жизнь", "щу́ка", "чита́ть", "люблю́", "ёлка", "язы́к",
             "но́вого", "мно́го", "друг", "зда́ние", "вокза́л", "е́сть", "сде́лать", "шесть", "цена́"]
    for t in tests:
        print(f"{t:14} {translit(t):16} {ipa_word(t)}")
