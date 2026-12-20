# Slovo handoff (2026-11-29)

> **2026-12-20: Repo GitHub'a taşındı (`Futik0007/lingo`).** Bundan sonra iş sadece bu repoda; Mac'teki `~/Lingo` klasörüne yazılmaz. Her push'ta CI imzasız `Slovo.ipa` derleyip `latest` sürümüne koyar, uygulama Ayarlar → Güncelleme üzerinden AltStore ile güncellenir (bkz. `README.md`). "Nothing is committed" notu artık geçersiz: ilk commit bu taşıma.

Slovo is a personal iOS app + home-screen widget for learning Russian (also en/de/fr/es/it), with Turkish
as the translation language. The owner speaks Turkish; reply to them in Turkish. Russian is their own
target language, so Russian quality comes first.

Work is split into two parallel tracks that touch **different files**. Pick one track per session.

## Before starting in parallel

- **Nothing is committed to git yet** (the repo has no commits). Commit a baseline first, with the
  owner's OK, so each track's changes can be reviewed and two sessions can use separate worktrees.
- Only **one session builds Xcode or installs on the phone at a time**: `make sim` / `make install`
  write into `build/` and regenerate `Slovo.xcodeproj`. Track A (content) does not need Xcode at all.

## Shared facts

- Build tooling: XcodeGen (`project.yml`) + `Makefile`.
  - `make sim`: simulator build.
  - `make install DEVICE=00008160-000E4D1010214036`: builds and installs on the owner's iPhone 18 Pro
    over Wi-Fi (phone unlocked, same network).
  - Free Apple ID: the install expires after 7 days, then reinstall.
- Content: `content/words/<lang>/NN_name.json` → `python3 -I content/pipeline/build.py` → `Shared/Resources/slovo.sqlite`
  (bundled into the app). Report: `content/build-report.txt`. Coverage table: `python3 -I content/pipeline/coverage.py`.
- **Word IDs are stored in the user's progress.** Each language has a fixed ID block
  (ru 1.., en 100001.., de 200001.., fr 300001.., es 400001.., it 500001..). Within a language:
  only append (new files sort after old ones, new entries at the end). Never reorder or delete entries,
  never newly set `skip`. Editing an entry's text in place is fine.
- Status notes live in `content/CONCEPTS.md` (top "Status" block). Keep it current.

---

## Track A: content (owns `content/**`, `Shared/Resources/slovo.sqlite`)

Goal: keep adding word batches systematically, same concepts in all six languages, until the usage limit.

Current: batches 03–23, 4,364 words (ru 765, en 726, de 722, fr 716, es 716, it 719), build 0 problems.

### Workflow per batch
1. Pick concepts: `python3 -I content/pipeline/gaps.py` lists high-frequency Russian lemmas that are
   missing (verbs already covered through an aspect partner are filtered out in the last line).
   Check collisions in every language: `python3 -I content/pipeline/have.py <term> ...`
   (matches `w` and the English gloss).
2. Write `content/words/<lang>/NN_name.json` for all six languages (same file name everywhere).
3. Run `build.py` after each file. Fix every `!` line. Then check `content/build-report.txt`:
   - "ambiguous stress" lines: mark the right stress by hand with `{A}` after the vowel (`сло{A}ва`).
   - "frequency picks": check that each picked stress fits the sentence.
   - "matched only through `also` or a short stem": check by eye.
4. Add the batch's concept list to `content/CONCEPTS.md` and update the Status block.

### Entry format and rules (see the top of `content/CONCEPTS.md`)
- `{"w","pos","lvl","t":[topics],"tr","en","ex":[[text,tr,en],...]}` plus optional `also`,
  `gender` (fr/es/it nouns), `stress`, `essential` + `e` (emoji, survival words only).
- 2–3 examples; the first one at most 60 characters (shown on the widget).
- Every example must contain a form of the word. Latin languages: a 4-letter stem match. Use `also`
  for irregular forms, e.g. `"also":["meur","mort"]`. Russian: real forms from OpenRussian, including the
  aspect partner. For a partner OpenRussian doesn't link, add it to `also`, e.g. `"also":["повернуть"]`.
- Russian `w` is the imperfective infinitive; the perfective comes in as the partner automatically.
- Russian homographs: set `"stress":"па{A}хнуть"` to pick the right lemma.
- `tr` is natural Turkish, not word-for-word. In the **en** files, `en` is a short definition,
  not the word itself.
- French puts a space before `? ! :`. German nouns carry the article in `w`.
- Duplicates across batches: merge the new meaning into the existing entry (as with Italian `salvare`)
  instead of adding a second entry.

### Next batches
- **24_abstract_nouns:** feeling, meaning/sense, dream, reason, fear, result, goal, plan, decision,
  memory, happiness, future, mind, interest, quality, possibility, problem, law, century, group, soul,
  glance, shoulder, lip, corner, pocket, stone, yard, corridor, uncle, bill (check each with `have.py` first).
- **25_adverbs_connectors:** however, as if, in general, why/what for, totally, among, around, both,
  from where, especially, for example, (to) there, really, too, against, a little, quietly, often,
  forward, quite, slowly, clearly, otherwise, one day, past, by the way, instead of, down, enough, so much,
  for the first time, home(wards).
- After that: more lemmas from `gaps.py`, grouped by topic.

### Pitfall (this already destroyed a file once)
Never write `open(p, "w").write(open(p).read()...)`. Opening for write empties the file before the read.
Read into a variable first. Validate JSON after every scripted edit.

---

## Track B: app (owns `App/**`, `Widget/**`, `Shared/**` except `Shared/Resources/`, `project.yml`, `tools/**`)

### Speech (current design, 2026-11-30)
- Plain text by default; IPA only where the voice can't know the stress. See `tools/speech/README.md` for the
  measurements behind every rule, and `needs_speech_ipa` / `speech_spans` in `content/pipeline/build.py`.
- `Speaker.speechSubstitutions` maps stored IPA to what Milena renders well; applied only to Milena voices.
- Widget silence: the app ends its process after background speech (`Speaker.backgroundIdleHandler` in SlovoApp).
- `SpeechLog` writes every tap to `Documents/speech-log.txt` (pull with devicectl, timestamps UTC).
- Status buttons are always on screen (the owner rejected a pop-up row): medium = 2×2 pad (Öğreniyorum,
  Neredeyse / Öğrendim, Sonra), small = one row of four, large = four pills with "when it comes back".
  The current status is filled. After a tap the widget shows a short note (`Celebration.kind`, 1.6 s) with
  when the word comes back; Öğrendim keeps the 3.5 s "Öğrendin!" card.
- Review share grows with the overdue backlog (1/3 → 1/2 → 2/3 → reviews only above 20), measured by a 90-day
  simulation: a fixed 1/3 let the backlog grow without limit.
- Learned words come back once as a check after 45 days without the widget or the quiz showing them
  (`knownCheckDays`, `checkedAt`). New words shown only by the timer, with no tap on them (`engaged`), may come
  back after 2 days; words the user did something with stay away 14 days.
- A new language or level resets the quiz (`state.quizKey`): new question, streak and second tries cleared; best
  streak and today's ring stay. Quiz filler words (when few are learned) stay within level + 1.
- Both quizzes (widget and in-app) use `WidgetQuizEngine.recordAnswer` (streak, daily ring, retry, demotion).
- Backup (`App/Backup.swift`): automatic copy in Documents on every background (visible in Files), export and
  restore in Settings. Restore through the file picker is not yet tested on a device.
- Reviews (`Engine.nextInterval`): Öğreniyorum → tomorrow; Neredeyse → 3 days, then ×2.3 each time (cap 90);
  Öğrendim leaves the rotation. A shown-but-unmarked review moves on by its gap. Reviews take every third pick
  (`state.pickCount`), every second with a backlog over 8.
- Levels: `build.py` caps Russian levels by frequency (top 1,000 at most A2, top 3,000 at most B1; listed in
  build-report.txt). `Engine.pick` takes every eighth new word from one level above; two above never come.
- Widget labels follow the translation language (`TranslationLanguage.text(tr, en)`), not always Turkish.
- App icon: `tools/icon/make_icon.swift` renders `App/Assets.xcassets/AppIcon.appiconset` (light, dark, tinted).
- Quiz widget (`Widget/QuizWidget.swift`, `Shared/Core/WidgetQuizEngine.swift`): learned words as 3-option
  questions, in turn word → meaning, meaning → word, listening (tap "Dinle", pick the meaning). Streak, daily
  ring (goal 10), answer pause then the next question (timeline entry). A wrong answer sends a learned word
  back to Neredeyse for tomorrow and asks it again 3 answers later (`quizRetry`). Meant to sit in a Smart
  Stack with the word widget.

### How speech was measured (`tools/speech/`)
Mac's Milena voice uses the same engine as the phone's default Russian voice.
```bash
cd tools/speech && swiftc -O render.swift -o render
./render "обычный" "ʌˈbɨtʃʲnɨj" out.caf && afconvert -f WAVE -d LEI16@44100 -c 1 out.caf out.wav
./render "обычный" - plain.caf   # "-" = no IPA, the voice's own reading (the reference)
```
- `hiss.py a.wav b.wav`: shows where the high-frequency frication is (ш щ ч ж с) and for how long.
- `lens.py "слово|ipa1|ipa2"`: voiced length of plain vs. each IPA variant (needs `./render` here).
  A much shorter word usually means a symbol was dropped.
- `formants.py`: rough F1/F2 per frame, to tell vowel quality ("а" vs "и").

Rule that worked: compare every variant against the voice's plain-text reading, and pick the variant
that matches it in hiss, length and vowel quality.
