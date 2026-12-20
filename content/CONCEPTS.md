# Content plan

Every language covers the same concepts, grouped into numbered batches. A batch has the same
file name in every language folder (for example `03_people_home_food.json`), so coverage is easy to compare.
A language skips a concept it already has (the build warns about duplicates).

Rules for every entry:
- 2–3 examples; the first one at most 60 characters (shown on the widget).
- Each example contains a form of the word (the build checks; add `also` for irregular forms).
- Turkish (`tr`) is natural Turkish, not word-for-word; English (`en`) is a short gloss.
- Nouns in fr/es/it carry `gender`; German nouns carry the article in `w`.
- `essential` + emoji `e` only for survival words.

Check progress: `python3 -I content/pipeline/coverage.py`

Status (2026-11-30):
- Joint batches 24–27 added in all six languages (abstract nouns, concrete nouns, frequent verbs, adjectives).
- From batch 28 on, **Russian only** (the user's request; other languages wait): 28 adverbs, 29 connectors,
  30–31 frequent nouns, 32 everyday verbs, 33 home/feeling verbs, 34–35 adjectives, 36 food, 37 jobs/family,
  38 animals/transport/home, 39 clothes/items, 40 nature/health/city, 41 emotions, 42 sports/leisure,
  43 travel/money, 44 people-action verbs, 45 tech/work, 46 character adjectives, 47 mind/change verbs,
  48 body, 49 health, 50 routine verbs, 51 city places, 52 landscape/plants, 53 weather, 54 school,
  55 university, 56 media/arts, 57 traits, 58 prepositions/place, 59 indefinite pronouns, 60 colors/ordinals,
  61 time/quantity, 62 B1 verbs, 63 adverbs, 64 home items, 65 motion verbs, 66 Russian food, 67 expressions,
  68 frequent abstract nouns, 69 frequent verbs, 70 society, 71 frequent adjectives.
  72 particles/adverbs, 73 seasons + frequent nouns, 74 everyday adjectives, 75 frequent adverbs, 76 numbers,
  77 adjectives (gap list), 78 verbs (gap list), 79 adverbs (gap list), 80 nouns (gap list), 81 social verbs.
  82–83 adjectives, 84 nouns, 85 verbs, 86 adverbs, 87 nouns, 88 adjectives, 89 verbs/adverbs (all from the gap list).
  90 nouns, 91 adjectives/verbs, 92 everyday nouns, 93 abstract nouns (gap list).
  94 mixed, 95 nouns, 96 adjectives/verbs, 97 animals, 98 clothes, 99 verb pairs, 100 fruit/veg/food.
  101 city services, 102 tech verbs, 103 people/family, 104 travel, 105 household verbs, 106 states,
  107 verbs/adjectives, 108–109 nouns (gap list).
  110 stationery/holidays, 111 sports/hobbies, 112 cooking, 113 body verbs, 114 emotions, 115 nouns, 116 adjectives.
  117 verbs, 118 frequent nouns, 119–120 frequent verbs, 121–122 frequent adjectives.
  123–124 nouns, 125 mixed basics, 126 adjectives.
  127 environment/society, 128 shopping/money, 129 home, 130 driving, 131 work, 132 grammar terms,
  133 abstract nouns, 134 daily verbs, 135 nature/space, 136 restaurant, 137 anatomy, 138 function words.
  139–140 adverbs, 141 hyphenated adverbs (по-русски, по-моему, во-первых…) and discourse words.
  142 weather extra, 143 life events, 144 culture/arts, 145 appearance, 146 character, 147 mind/motion verbs.
  148 evaluation adverbs (осторожно, приятно, домой…), 149 everyday adjectives, 150 verbs (rules, war, arithmetic),
  151 abstract/people nouns, 152 household items, 153 documents/offices, 154 health (бинт, мазь, сыпь, гипс,
  аптечка, головокружение, хирург, окулист, коляска…), 155 abstract/society nouns (пора́, товарищ, отдел,
  предприятие, принцип, режим, понятие, сожаление, мгновение…), 156 frequent adverbs (направо, налево,
  поскольку, вовсе, заодно…), 157–158 frequent verbs (глядеть, браться, выдавать, попадаться, обеспечивать…),
  159 frequent adjectives (иной, прежний, крайний, малейший, характе́рный…), 160 everyday nouns (задание, мода,
  свидание, сарай, контора, деталь…), 161 abstract nouns (одиночество, этап, требование, любопытство…),
  162 society/science nouns (училище, кадр, министерство, вещество, лёгкое…), 163 Russian food and culture
  (ряженка, вареники, окрошка, самовар, матрёшка, валенки, Дед Мороз…), 164–165 frequent verbs (переживать,
  владеть, хранить, нуждаться, учитывать, избавляться, допускать…), 166–168 frequent adjectives (неплохой,
  очевидный, справедливый, хронический, головной, безнадёжный, традиционный, здешний…), 169 core nouns (ложь,
  прогулка, поцелуй, гараж, перерыв, командировка, килограмм…), 170–171 B1 nouns (приключение, примета, обычай,
  стихотворение, жажда, адвокат, мероприятие…), 172–174 adverbs (либо, больно, нету, сидя/стоя, насквозь,
  вопреки, чересчур, поблизости, приблизительно, наедине, определённо, хорошенько…), 175–177 verbs (нервничать,
  дружить, влиять, ухаживать, обожать, путать, воспринимать, привлекать, сопротивляться, наслаждаться,
  вмешиваться, издеваться…), 178 verbs (шевелить, раскрывать, охотиться, подводить…), 179–182 nouns (аппетит,
  обещание, переводчик, валюта, объявление, кукла, грамм, растение, село, скамья, обман, каблук, мэр, печаль,
  сорт, контракт, эксперт, минутка, соглашение…), 183 adjectives (прокля́тый, разви́тый, книжный, польский,
  финский, налоговый, крупнейший…), 184–185 verbs (путешествовать, увлекаться, преподавать, украшать, голосовать,
  кусать, лаять, хвастаться, придерживаться, вязать, цвести…), 186 verbs (высказывать, расплачиваться,
  ориентироваться, сожалеть, клевать…), 187–188 nouns (литр, отчество, букет, урожай, почерк, кислород,
  неправда, новичок, пятёрка, удостоверение, топливо, митинг, ветеран, живопись, претензия…), 189–190 nouns
  (пульт, тупи́к, аудитория, композитор, чушь, персонаж, побережье, вероятность, кафедра, профиль…).
  Totals: ru 4575, en 807, de 802, fr 795, es 789, it 796 (installed on the iPhone 2026-11-30).
- дома after у/от/до/из/без/для/вокруг/около/возле/напротив/мимо… is до́ма (context rule).
- Numerals: after два/три/четыре/оба the genitive singular stress is forced (три яйца́, два сло́ва).
- build.py warns when a key appears twice in one entry (JSON keeps only the last).
- стоит rules: price words (приблизительно, порядка, дороже…) and стоит + infinitive (worth doing) give сто́ит.
- Everyday readings (2026-11-30): `openrussian.EVERYDAY_READING` makes по́лка (not полка́ of полк) and пода́ть
  (not по́дать "tax") win; found by reviewing all 378 homograph readings used in examples. Multi-word entries
  (Дед Мороз) now match their examples as phrases.
- Aspect partners: an entry can set "partner": [...] to replace OpenRussian's list ([] = none); fixed полагать,
  распахивать, считать, засыпать.
- Levels (2026-11-30): build.py caps Russian levels by frequency (top 1,000 at most A2, top 3,000 at most B1);
  the changes are listed in build-report.txt. Hand levels stay in the files.
- Pronoun stress fixed (2026-11-30): OpenRussian has only base forms for pronouns/determiners/numerals, so case
  forms got an unrelated word's stress (нашей → наше́й in 6 sentences). `openrussian.CLOSED_CLASS` now gives
  their correct forms. Also fixed: "Тебе кого-то звонил" → "Тебе кто-то звонил" (batch 59).
  Spot check of frequency-picked stresses: 45 of 45 sampled right; all 52 сто́ит/стои́т sentences right.
- ID bug fixed (2026-11-30): batch files were sorted as text, so 100_… landed between 10_ and 11_ and every
  1xx batch shifted the IDs of batches 11–99 (installs from batch 100 to 140 had shifted IDs). build.py now sorts
  by the numeric prefix: batches 01–99 are back to their original IDs and new batches only append.
- Rules: по́лкам, глаза́/гла́за, земли́, души́, ле́са (after genitive contexts), ви́на (wine) after an adjective/container.
- Rules: добро́, воды́, волна́, страны́/стра́ны, горы́ after вершину.
- Rules: ру́ки/руки́, го́ры/горы́, го́рода/города́, це́ны/цены́ (genitive after a preposition), sentence-initial Пропусти́те.
- Rule: plural слова́ after учу/новые/эти/свои… (до сло́ва stays genitive).
- Rules: по утра́м, plural adjective + и́гры, я́йца (яйца́ after из/без/…), бо́льно.
  (If an install prints the old word count, the phone was unavailable: check `xcrun devicectl list devices`.)
- More rules: с дру́гом, мо́ря after от/до/у/из, утра́, Я мо́ю / мо́ю посуду, нача́ло, sentence-initial imperatives
  (Спроси́те, Заходи́те, Выходи́те…).
- Rules added: в саду́, до́ма before punctuation, с сы́ром, па́хнет/па́хнут, ле́та, в сре́ду, в … году́.
- Check after each batch: frequency picks for the new examples, and that no multi-syllable word is left unmarked
  (add missing forms to extra_stress.py).
- `content/pipeline/extra_stress.py`: stresses for forms the dictionary lacks (него́, на́ша, тобо́й, бу́дешь, names).
  Every multi-syllable word in the Russian examples now carries a stress mark.
- More rules: ле́та, еду́ after an adjective (уличную еду́), в сре́ду, в … году́. Names fixed: Толсто́й, Со́чи.
- Pipeline: an entry's explicit `stress` (or a lemma missing from the dictionary) is copied into its own examples;
  `при` is never marked; "как дела" → дела́; the price rule needs сто as a whole word (стоит стол ≠ price).
- More pipeline rules: полка forms → по́лке/по́лку/по́лки; берегу → берегу́; the price rule knows more numbers
  (четырнадцать, двести…). Rules skip words that already carry a hand mark (no double accents).
- From 68 on, gaps come from OpenRussian frequency (most frequent lemmas not yet covered).
- Pipeline rule: кому → кому́ (the dictionary only has ко́му from ком). Audit found до́мой → домо́й (fixed).
- Hyphenated words (кто-то, из-за) are supported: give `"stress"` (кто{A}-то) and mark examples by hand.
- Don't add `skip` to an entry in a batch already installed on the phone: it shifts later word IDs.
- Stress review: the build's frequency picks (build-report.txt) are silent and were often wrong
  (сыро́м, бе́регу, полке́, в душе́ = shower, за́нятой, во́лна lemma); all were fixed. Review the picks for new
  examples after every batch and force the right stress with `{A}` (or `"stress"` for the lemma).
- Pipeline: word files may write stress as `{A}`; `also` forms count as the word even if the dictionary
  lacks them (старше); `skip: true` keeps an entry out; price rule now also catches "стоит около/примерно …".
- App: stressed ы is shown as ь + ı́ so the mark sits on the bar (String.stressShown, display only).

Previous status (2026-11-29, evening):
- Built: catch-up 03–06 and joint 07–23 in all six languages, 4,364 words
  (ru 765, en 726, de 722, fr 716, es 716, it 719); build: 0 problems.
- On the iPhone 18 Pro: this build (installed over Wi-Fi with `make install DEVICE=00008160-000E4D1010214036`).
- Word IDs: each language has a fixed block (ru 1.., en 100001.., de 200001.., fr 300001.., es 400001.., it 500001..).
  Within a language only append; never reorder or delete entries.
- Speech (2026-11-30, reworked): the voice reads plain text best; its IPA support is poor (see tools/speech/README.md).
  Speech now sends IPA only for ~1% of words and ~3% of sentence words: context homographs (до́ма/дома́, сло́ва/слова́),
  true homograph entries unless the voice was measured right, and 10 words the voice measurably stresses wrong
  (content/pipeline/native_stress.tsv). Column words.speak_ipa; words.ipa stays for display.
  Found and fixed two OpenRussian errors this way: подде́рживать, ука́зывать (openrussian.py SUFFIX_STRESS_FIX).
- Silent widget taps: iOS won't reopen the audio session for a suspended app (561015905). The app now ends its process
  after background speech goes idle; the log showed 7/7 taps working afterwards. Log: Documents/speech-log.txt.
- Widget "freeze" (taps answered only after a long wait): SpeakIntent waited for the whole utterance and,
  when speech never started, until iOS killed it. It now returns once speech starts; a watchdog resets a
  stuck synthesizer after 2 s. Both installed; waiting for the user to confirm on the phone.
- Nothing is committed to git.

## Catch-up: en, de, fr, es, it reach the Russian core (ru already has these)

03_people_home_food: person, mother, father, brother, sister, child, husband, wife, name, apartment,
kitchen, window, door, table, chair, bed, key, bread, milk, meat, fish, apple, tea, coffee, lunch,
dinner, dog, cat, teacher, school, book, car, bus stop, hospital, café, bank, park, market,
colleague, meeting, question, answer, word, language

04_verbs: think, ask, answer, do, love, sleep, play, pay, open, close, begin, finish, call, arrive,
leave, come, send, receive, take, give, stand, sit, lie, run, walk, cook, wash, can, say, like,
be afraid, hope, believe, decide, show, tell, meet, sell, cost, dance, sing, swim, rest, smile, cry,
laugh, speak, see

05_time_adjectives: yesterday, now, here, there, very, three, four, five, hundred, how, what, day,
night, morning, evening, week, year, hour, minute, white, black, green, snow, new, old, beautiful,
interesting, warm, tasty, fast, difficult, easy, favourite, quiet, loud, free, ready, far,
straight on, together, then, first, already, still, also

06_body_nature_city: leg/foot, eye, heart, sea, river, tree, flower, sky, metro, clothes, shirt,
jacket, shoes, medicine, discount, snow

## Joint batches: all six languages (ru included)

07_food_kitchen: sugar, salt, egg, cheese, butter, rice, soup, vegetable, fruit, potato, tomato,
chicken, juice, wine, beer, glass, cup, plate, knife, fork, spoon, fridge, sweet, salty, fresh,
to order, full (not hungry), dessert, pepper, bottle

08_feelings_people: sad, angry, surprised, bored, calm, to worry, love, friendship, man, woman,
boy, girl, neighbour, guest, grandmother, grandfather, son, daughter, parents, young, kind, clever,
funny, polite, shy, age, birthday, to be born, to marry

09_work_study_tech: office, boss, salary, computer, internet, email, password, message, to download,
student, university, lesson, homework, exam, pen, paper, to explain, to translate, mistake, example,
page, dictionary, photo, project, holiday

10_travel_city: passport, luggage, suitcase, map, road, bridge, square, building, church, museum,
theatre, cinema, beach, mountain, island, village, country, border, flight, plane, ship, bicycle,
to book, entrance, exit, north, south, east, west, toilet

12_function_words: I, you, he, she, we, you (pl.), they, this, that, my, your, our, who, where to, only,
much, all, every, other, and, but, or, if, because, in, on, with, from, for, without, about, after,
until, between, under (languages skip what they already have)

13_frequent_core: life, place, once/occasion, thing, face, end, voice, ground/earth, world, truth, part,
light, history/story, idea, conversation, forest, wall, back, body, letter, war, last, main, tall/high,
real, heavy, long, strong, simple, strange, short, dark, wide, empty, clean, next, best
(ru also: время, дело, случай, мысль, путь, девушка, отец, мать)

14_frequent_verbs: become, seem, stay, go out, come back, count, recognise, notice, hear, feel, continue,
try, hold, lift, enter, put, throw, leave (behind), bring, lose, change (en also: have; ru also: иметь,
находиться, просить, называть, молчать, класть, успевать, появляться)

15_modals_adverbs: must, need, may/allowed, forbidden, such, which, most, own, nothing, nobody, suddenly,
of course, almost, again, immediately, completely, even, although, several, probably, here is

16_everyday_more: so/like this, therefore, side, strength, Russian, any, famous, similar, huge, different,
acquaintance, scary, usual/normal, yellow, air, step, attention, ear, finger, shout, finally, ago,
a long time, except, exactly, moment, local (en also: be, get up; ru also: который, единственный, уметь,
стараться, вспоминать, забывать, вставать, останавливаться, родной)

17_home_clothes_shopping: sofa, lamp, shower, bathroom, towel, soap, mirror, wardrobe, floor, carpet,
pillow, blanket, TV, balcony, stairs, storey, dress, skirt, trousers, hat, coat, socks, bag, umbrella,
wallet, size, cash, receipt, queue, rubbish

18_nature_animals_hobbies: horse, cow, bird, bear, wolf, mouse, grass, leaf, mushroom, berry, lake, star,
moon, wind, cloud, music, song, film, painting, guitar, football, game, sport, team, ball, hobby

19_health_emergency: pain, fever, cough, cold, tooth, dentist, ambulance, police, fire, dangerous,
accident, blood, nose, mouth, hair, stomach, neck, knee, allergy, pill, healthy, health, prescription,
insurance, nurse

20_tech_media_money: number, address, website, app, screen, charger, to charge, keyboard, to print,
printer, to delete, to save (file), news, newspaper, magazine, advert, radio, camera, video,
cash machine, to earn, to spend, to save (money), change (money back)

21_verbs_everyday: wear, carry, fly, drive, fall, break, win, repair, tidy up, get dressed, wake up,
fall asleep, hurry, be late, visit, invite, agree, argue, joke, kiss, hug, move house, rent, build,
grow, cut, draw, forgive, thank, choose

22_adjectives_more: soft, hard, wet, dry, thick, thin, deep, narrow, round, spicy/sharp, bitter, sour,
poor, rich, lazy, brave, honest, nervous, correct, wrong, impossible, necessary, special, modern, dirty,
comfortable, safe, ugly

23_verbs_more: mean, happen, approach, imagine, exist, die, offer, be enough, demand, use, allow, add,
repeat (ru only), promise, wish, get used to, smell, refuse, disturb, stop doing, create, disappear, burn,
touch, rescue, turn, check, describe, compare, fill in (it: rescue merged into salvare in batch 20)

Next batches: pick the highest-frequency Russian lemmas (OpenRussian `rank`) not yet in words/ru,
group them by topic, and mirror the same concepts in the other languages.

11_days_months_numbers: Monday … Sunday, January … December (as groups), six … twenty, thousand,
first … third, half, quarter, early, late, soon, sometimes, usually
