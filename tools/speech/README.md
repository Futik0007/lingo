# Speech measurement tools

The app speaks Russian with Apple's voice (Milena on the owner's iPhone). These tools render the same voice
on the Mac and measure the audio, because nobody here can listen. The Mac's compact Milena reproduced every
problem the owner heard on the phone (спасибо → "spisibi", обычный → "abıtnıy", груша → "grushi").

## What we learned (2026-11-30)

- **Plain text is the voice's best reading.** Its own lexicon gets vowel reduction, consonants and the stress
  of base forms right. A stress mark (U+0301) in plain text changes nothing (PLAN.md, phase 0).
- **IPA is the only way to force stress, but the voice's IPA support is poor.**
  - ə is read exactly like ɪ ("и"); ɤ turns into "и" after ш/ж/ч (ʌ stays "а" there); ɐ is often dropped.
  - ɕ, ʂ, ʐ and ɫ are dropped; t͡ɕ becomes "t"; t͡s is weaker than the native ц.
  - Full vowels at the end of a word get too long and pull the heard stress there: final "a" moved the stress in
    every word tested (мо́ря, неде́ля, ня́ня, история), so final reduced vowels stay ɤ.
  - Unsupported symbols (ă, ɑ, ʦ, ʧ) cut the word off.
  - `Speaker.speechSubstitutions` (Shared/Speech.swift) maps the stored IPA to what works best on Milena.
- **So IPA is sent only where the voice can't know the stress** (content/pipeline/build.py, `needs_speech_ipa`):
  - sentence words whose form has several stresses in the dictionary (сло́ва/слова́);
  - true homograph entries (за́мок/замо́к) unless the voice was measured clearly right on them;
  - words the voice was measured stressing wrong (`content/pipeline/native_stress.tsv`).
  - a sentence word is skipped when our stress is also its clearly most frequent reading (уже́, not у́же).
  Result: 41 of 3,537 words and 552 of 19,035 sentence words get IPA; the rest are read as plain text.
  Checked: homograph pairs come out right in 25 of 25 measurable cases (до́ма/дома́, сло́ва/слова́, ру́ки/руки́…);
  sentences with spans keep their length (0.97–1.07× plain, no cut-offs), and до́ма/дома́ differ inside a sentence.
- **Not verified:** native stress was measured for base forms only (1,672 right, 10 wrong, 1,483 unsure). Inflected
  forms in sentences, and forms skipped as "the voice will guess", rest on the assumption that the voice follows
  frequency. A run of the same two-measurement check over distinct example forms would close this.
- **Silence on the widget was not pronunciation.** iOS refuses to reopen the audio session for a suspended
  app (561015905). The app now ends its process when background speech goes idle. See `SpeechLog`.

## Tools

Build the renderer once: `swiftc -O render.swift -o render`

| Tool | What it does |
|---|---|
| `render TEXT IPA|- out.caf [spans]` | Renders TEXT with Milena; `-` = plain text, else IPA over all of it; spans = `[[start,len,"ipa"]]` like the app's sentences. Convert with `afconvert -f WAVE -d LEI16@22050 -c 1 out.caf out.wav`. |
| `lens.py "слово|ipa1|ipa2"` | Voiced length of plain vs each IPA variant (a much shorter word = a dropped symbol). |
| `hiss.py a.wav …` | Where the high-frequency hiss is (ш щ ч ж с ц) and for how long. |
| `vowels.py a.wav …` | Per voiced segment: length, loudness, F1/F2. а ≈ F2 1000–1700, и ≈ F2 > 2300. |
| `formants.py a.wav …` | Rough F1/F2 per frame. |
| `contour.py a.wav …` | Loudness every 20 ms. |
| `stress.py a.wav …` | Syllable nuclei and which one the voice stresses (loudness × length). |
| `contexts.py` | Table: reduced-vowel symbols × consonant type × position (pre/post-stress, final). |
| `stresscheck.py validate|native OUT.tsv [N]` | Mass run over the database (resumable). |
| `verdicts.py native.tsv` | Writes `content/pipeline/native_stress.tsv` (right / wrong / unsure per word). |

## Limits of the stress detector

Reliable only when it finds every syllable and the winner is clearly ahead (margin ≥ 0.15): about 90% agreement.
It is biased towards the last syllable of an isolated word, because the voice lengthens phrase-final syllables.
A "wrong" verdict therefore needs two confident measurements: the plain reading clearly elsewhere, and our IPA
reading clearly on the dictionary syllable.

## Speech log on the phone

Every tap writes to `speech-log.txt` (App Group; the app copies it to its Documents). Read it with:
```bash
xcrun devicectl device copy from --device 00008160-000E4D1010214036 --domain-type appDataContainer --domain-identifier com.fuad.slovo --source Documents/speech-log.txt --destination ./speech-log.txt
```
Timestamps are UTC.
