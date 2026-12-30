# Changelog

## Unreleased

- Исправлена транскрипция хамзы васл, ассимиляции, танвина и корневых согласных в азкарах и дуа.

- В `PrayerSettings` можно задать углы фаджра и иша. Смена метода сбрасывает
  ручные углы. `addCurrentCity` принимает параметры расчёта при добавлении города.

- «Азкары и дуа» загружаются из одного `assets/azkar/azkar.json`.
  Подборка «Дуа на все случаи жизни» использует `chapters` и `collectionDuas`.
  Сохранены все 388 идентификаторов, 33 перенаправления, слова и источники.
- При обновлении используйте `DuaChapter`, `DuaSection`, `Zikr.duaId`,
  `Zikr.isDua`, `Zikr.fromDuaJson` и передавайте единый документ в
  `AzkarCatalog.fromJson` без отдельного аргумента для глав.
  Перенесите прогресс глав на ключи `dua-<id>` и переименуйте семь записей
  утренних и вечерних азкаров с идентификаторами 50, 52, 54, 55, 57, 58 и 59
  с сохранением части имени после первого подчёркивания и префиксом `dua_`.

## 0.8.4

- Опубликованные расписания загружаются из компактных файлов по городам.
  Исходные JSON сохранены в репозитории. API расчёта и выбора города прежний.

## 0.8.3

- `duhaTimes(DayTimes)`: the Duha prayer window (sunrise + 15 min … Dhuhr − 10 min).
- Second timetables of a town («Магас 1», 38 places): `PrayerTablePlace.variantOf`; `PrayerTablesRepository.nearest` never picks them.
- `PrayerTablePlace.country` / `region` («Россия», «Чечня») for the city picker; set by name in `tool/prayer_tables/sources/regions.json` (namesakes checked by coordinates), written by `build_app_tables.py`.

## 0.8.2

- 14 more matn translations from asar-forum.com (5) and hadis.uk (9): az78, az79, az82, az85, az1035, h7-1, h22-1, h56-1, h58-3, h59-2, h74-1, h101-1, h114-1, h115-1 (10 new, 4 replacing hidden or doubtful ones). Footnote marks are dropped. 63 duas still have no matn translation.

## 0.8.1

- Matn translations of 89 azkar and duas taken from asar-forum.com (79) and hadis.uk (10): 70 new, 19 replace doubtful ones. The text is a verbatim slice of the publisher's page, credited in `sourceExt` («Перевод: asar-forum.com|hadis.uk»); footnote marks are dropped. 73 duas still have no matn translation.

## 0.8.0

- `ArabicTranscriber.lines`/`text` take an optional `translation` of the same dhikr: when the lines match, each line ends with the mark its translation line ends with, a line closing a sentence is read as a stop, and a note to the reader in the Arabic (a number or count words in brackets) is shown as the translation words it.
- Such a note is no longer read aloud when its Arabic is vocalised (az 25 «(ثَلَاثًا وَثَلَاثِينَ)»).
- **Breaking:** the corpus has no handwritten transliteration (`Zikr.transliteration` is null everywhere): the app generates it with `ArabicTranscriber`. `AzkarSearch` therefore no longer finds a dhikr by transliteration words.
- Content, section 2 of the review (owner, 2026-12-05; Zikro `docs/tasks/2026-12-04-content-section2/changes.md`): Quran azkar in Kuliev's translation; Arabic, translations, word glosses, hadith matns and references corrected; nothing of our own inside an ayah; dua 69-1 is the wording of at-Tirmidhi 3451; az 152 and 1030 matns replaced; small errors of matn translations fixed.
- A `"value": null` row of the dua text fixes removes the field. The data was changed through the importer tables; a full import from the pinned sources has not been run.

## 0.7.1

- Content fixes after a second review (owner, 2026-12-04): az 112 is counted 10 times and az 127 three, as their matns say; az 80 ends before «وَارْفَعْنِي», which its hadith does not have.
- Matns replaced: az 5 and 20 (al-Adab al-Mufrad 1199, which matches both cards; the translation of the other wording is gone), dua 123-1 (al-Bukhari 1751) and 129-1 (Muslim 1966, 1967 with Abu Dawud 2795, no translation); «الدَّيْنَ» vowelled in az 121 and dua 30-9.
- Russian text: az 3 and 13 virtues, az 85 and 129 translations, az 8 matn translation, the 7:205 quote, the gloss of dua 64-1; notes of dua 17-4, 26-2, 30-7, 33-1, 47-3, 62-1, 72-2; narrations of 24-3 and 124-2.
- Applied to the committed JSON by the importers' own functions; no full import.

## 0.7.0

- Azkar of a hadith carry its matn (`hadith.arabic`) with a published Russian translation where one exists (`tool/azkar_hadiths.jsonl`); their `sourceExt` is a ready-made reference and `source` may be null. References name a number for every collection.
- 217 of 218 duas (all but the Quran-only 3-4) carry their hadith the same way (`Zikr.hadith`, `tool/dua_hadiths.jsonl`), 123 with a published Russian translation (HadeethEnc.com, isnad.link, credited in `sourceExt`). For 49-1, 49-2, 58-2 and 59-2 it is a scholar's passage, and the credit says whose words it is.
- Translations of matns found wrong in a re-check are not shown (`"translation": null` in the hadith tables); az 60 and dua 26-7 get the translation of their own hadith.
- Owner, 2026-12-04: the translations of az 4, 6, 12 and 19 matns are shown again, corrected; «Он всё может» and the other renderings of «على كل شيء قدير» read «над каждой вещью мощен» in dua and matn translations (the Quran verses az 1008 and 1030 are left as published).
- Owner, 2026-12-04: dua 126-1 is counted 7 times, 132-1 and 132-2 a hundred, as their hadiths say; «Нет божества, достойного поклонения, кроме одного лишь Аллаха… Ему принадлежит власть» in every dua translation with this formula.
- **Breaking:** `ZikrCategory.other` («Важные азкары») is gone with its azkar; three of them stay in `hundredDua`. Remove the app's `other` cases before updating `ref`.
- **Breaking:** «Перед сном» and «После намаза» of the dua list are no longer chapters: the `night` and `afterSalah` collections take them over (`night` 15 azkar, `afterSalah` 11). The chapter document lists the added duas in `collectionDuas`; an app that builds the chapter document itself must keep that key. 55 chapters, 209 duas in chapters.
- `AzkarCatalog.currentId` maps a removed id to the dhikr that replaced it (`aliases` of both documents). Apply it where stored ids are read (bookmarks).
- Content (owner's decisions, 2026-12-03): «ас-Саджда» removed from the before-sleep dua 30-12 as not authentic, al-Mulk stays, now cited by at-Tirmidhi 2891 (its virtue) and by Ibn Mas‘ud's words on reading it at night (al-Hakim 3839; al-Albani, Sahih at-Targhib 1475, hasan) instead of 3404, which names both surahs; az 26 repeats 10; az 57 gets a note that it follows the morning prayer; the dua after the azan (17-4) ends at «الَّذِي وَعَدْتَهُ» without al-Bayhaqi's addition.
- One way to write references (owner, 2026-12-03): «Коран: 2:255» instead of bare «Коран»; azkar get an optional `reference` read as `Zikr.sourceText` (show it instead of `sourceCodes`); Sahih Muslim by ‘Abd al-Baqi's numbers (`tool/muslim_numbers.tsv`); Albani's edition of a Sunan is not repeated beside it; one spelling per collection; hadith `sourceExt` loses the «(48/106)» page.
- az 8 gets a note that it is also read before sleep (Ahmad 6597; al-Albani, as-Sahiha 3443), owner 2026-12-03.
- The data was rearranged by the importers' own functions applied to the committed JSON; a full import from the pinned sources has not been run.

## 0.6.1

- Up to three saved cities (`PrayerCities`, `PrayerCity`), each with its own place, table, calculation settings and shifts. `PrayerTimesService`: `cities`, `selectCity`, `addTableCity`, `addCurrentCity`, `removeCity`, `nameCity`, `selectNearestCity`.
- `settings` is the selected city's and every earlier method works on it, so an app with one place changes nothing. Its type is the same `ValueListenable<PrayerSettings>`.
- The earlier save reads as the only city; a lone city is still saved in that format. `load` now loads the table of every city.

## 0.6.0

- **Breaking:** Flutter 3.50.0 or newer is required (was 3.47.2). Move the app, its CI and fvm settings to Flutter 3.50 before updating `ref`. No code or data changes.

## 0.5.1

- Russian translations checked against the Arabic and against human translators (Nirsha’s translations of al-Qahtani and «Сады праведных», hadeethenc, asar-forum, Kuliev, Abu Adel); about 50 azkar and duas corrected (`tool/azkar_text_fixes.jsonl`, `tool/dua_text_fixes.jsonl`, `tool/azkar_extra.jsonl`). Rule: no words that the Arabic does not have; brackets added by earlier edits removed. Record: Zikro `docs/tasks/2026-11-24-translation-review`.
- سُبْحَانَ is «Пречист» everywhere (az 3, 12, 25, dua 97-1, 98-1 said «Слава»).
- az 20 (evening): «وَبِكَ أَصْبَحْنَا» added (Abu Dawud 5068, as in the dua collection), with translation, transliteration and glosses. Its recording does not have the phrase.
- Only `translation` changes apart from az 20; line counts unchanged.

## 0.5.0

- The dua collection by Саид аль-Кахтани moved here from Zikro with 57 chapters and 232 duas. Generated from the pinned `shakhbanov/dua-from-sunna` commit with reviewed line breaks, text fixes and situation titles. The output was byte-for-byte what Zikro shipped. **Rights:** the source repository has no LICENSE and the Russian translation is third-party. Zikro’s owner decided to include it, as did Yalla’s from 2026-11-20. Rights remain unconfirmed.
- The word glosses of the duas move too: `tool/words_ru.tsv` now holds all 421 texts, `words.json` has them and `tool/import_words.py` checks the dua texts as well. `load(words:)` stays for an app's own extras.
- Zikro keeps its recordings (`audio_map.json`, `tool/import_audio.py`): they are not part of the corpus.

## 0.4.0

- Word-by-word glosses of the azkar corpus move here from Zikro: `assets/azkar/words.json` (generated by `tool/import_words.py` from the hand-authored `tool/words_ru.tsv`, one cell per `ZikrWords.split` word, checked against every `azkar.json` text). `AzkarCorpus.load` now reads them, so `Zikr.wordGlosses` is filled for all 189 texts with no app data; the API only grows. A text whose word count changes (`azkar_text_fixes.jsonl`, `import_azkar.py`) fails the importer until its row is updated.
- `AzkarCorpus.load(words:)` still takes an app's own glosses and now adds them to the corpus's (the app's win on the same id): Zikro keeps only its dua rows (ids from 100000) and can drop the azkar rows and `words.json` of the corpus. Apps that pinned an older tag and ship their own copy of these glosses should delete it.

## 0.3.6

- Sources corrected after a reader's report (audit of the whole corpus against the hadith collections). az 7 («аллахумма инни ас'алюка-ль-афийа»): the attached hadith was Abbas's (Tirmidhi 3514), but the dua is Ibn Umar's (Abu Dawud 5074, Ibn Majah 3871); source now AbuDaud, IbnMajah, Ahmad and the hadith block is removed until a vetted translation of the narration is added. az 50 and 51 («асбахту ушхидука»): source AbuDaud (Abu Dawud 5069), not Tirmidhi (3501 is the plural form). az 49 («иннака афуввун»): the wording without «карим» is Ibn Majah 3850, so Tirmidhi, IbnMajah; the hadith reference names both. az 12: Muslim 2726 (48/106). Set in `tool/azkar_text_fixes.jsonl` (`value`). Apps that show the exact hadith of az 7 must handle a missing `hadith`.

## 0.3.5

- Verse numbers in the Quran azkar read as whole verses, as in the mushaf: «۝ N» (Arabic-Indic digits, the verse's number in the sura) ends the line of each verse of al-Ikhlas, al-Falaq and an-Nas (1–4/5/6), Ayat al-Kursi (255) and the end of al-Baqara (285, 286); the basmala line carries none. Set in `tool/import_azkar.py` (`VERSE_ENDS`). Only the Arabic changes: lines, words (`ZikrWords.split` joins a token without letters to the previous word) and transliteration (the sign and digits are silent) stay as they were. The Quranic duas (1001+) and az 13 quote parts of verses and stay unnumbered. Apps that add their own verse marks to 14–17 and 21 must drop them, or the numbers show twice.

## 0.3.4

- Hadith proofs corrected after a reader's report. az 3 («субхана-Ллахи ва би-хамдихи» ×100): Muslim 2692 (morning and evening, a hundred times) instead of Muslim 2694 («два слова лёгких для языка»), benefits rewritten. az 10 («радыту би-Лляхи Раббан…»): the hadith of al-Munaydhir (at-Tabarani, «...набиййан», said in the morning; al-Albani, as-Silsila as-sahiha 2686) instead of Abu Dawud 1529 (says «расулян», no time, no count); 3 → 1 repetition, source Tabarani, removed from evening (21). `tool/azkar_text_fixes.jsonl` lines may now carry `value` to replace a whole field. Apps with a headline per dhikr should update 3 and 10; apps that stored the evening order keep it, 10 drops out.

## 0.3.3

- Second text check against sunnah.com and the Arabic and Russian supplication collections: 28 more fixes (az 89 completed after Muslim 2717, az 151 tashkeel, translation errors). Word count changed in 89 (+2).
- Own supplications: `tool/azkar_extra.jsonl` adds 37 azkar that upstream lacks (25 Quranic duas, 12 authentic hadith duas), ids 1001–1037, appended to `hundred-dua` (100 → 137). Quranic continuations: az 100 + Ta-Ha 20:27–28, az 146 + Yunus 10:86. Source references are in `notes`; one new source code, `Hakim`. Content only; the API is the same. Apps that title the collection «100 дуа» should rename it; apps with per-word data must add rows for 1001–1037 and update 100, 146; apps that stored a collection order keep it, new ids are appended.

## 0.3.2

- Azkar text corrections from an audit of the whole corpus, checked against vocalised hadith texts, the supplication collection, the mushaf and published Russian translations: missing or wrong tashkeel (mostly in «100 дуа»), typos and split words in the Arabic, translation errors (Latin «O», wrong word senses, missing phrases). 238 fixes in 84 Arabic and 69 translation fields. The importer applies them from `tool/azkar_text_fixes.jsonl` (`{id, field, before, after}`, `before` unique in the field) after the line breaks. Content changes only; the API is the same. Apps with per-word data keyed to the Arabic (Zikro's word glosses) must update the azkar whose word count changed: 6, 7, 26, 37, 62, 77, 78, 83, 141.

## 0.3.1

- Morning and evening collections are complete. Upstream leaves ten dawn/dusk azkar (ids 50–59) in no group; the importer now adds them: morning 17 → 24, evening 16 → 22 (witnessing «ушхидука», blessings «ни'ма», «'афини фи бадани», the second «асбахна/амсайна», «'ильман нафи'ан» in the morning, istighfar ×100, salawat ×10). Content changes only; the API is the same, nothing to change in apps. Apps that stored a collection order keep it; new ids are appended.

## 0.3.0

- Transcription fixes found by reading the whole corpus. Output changes; the API only grows, nothing to change in apps.
  - Stop (pause): `lines` still stops at every line end (line-by-line display); `text` now stops only at the very end, the other lines keep their last vowel.
  - Capitals: a line starts with a capital only when it opens a sentence. New `sentenceStarts` on `lines`/`text`, built by `ArabicTranscriber.sentenceStarts(translation)` (previous translation line ends in «.», «!», «?», «…»). Without it: the first line and lines after Arabic sentence punctuation.
  - Connecting alif after a vowel: the word joins the previous one, long vowel shortened («мастатӏоӏт», general «ма‑стата‘ту»); «الَّذِي» loses its alif like an article («Бисмилля́хӏил‑лази», «Бисми‑Ллахи‑л‑лази»).
  - Name of God after a particle («بِاللَّهِ», «لِلَّهِ», «فَلِلَّهِ», «وَاللَّهُ») and with «ٱ» is read as Allah («билля́хӏи», «би‑Ллахи»); after a hyphen it keeps its capital («Бисми‑Ллахи»).
  - Hafs spelling: tatweel is not a letter (its dagger alif or hamza is read: «ила́хӏа», «я’у́духӏу»); a dotless ya with a vowel, sukun or shadda is ya («ал‑хьаййу», «шай’ин»).
  - Root waw read solid: «وَسِعَ», «وَسِعَتْ», «وَقَبَ», «وَضَعْتُ», «وَجَّهْتُ», «وَعَدْتَهُ».
  - An unvocalised note in brackets («(ثلاثاً وثلاثين)») is not read; vocalised bracketed text still is.

## 0.2.0

- Transcription: `ArabicTranscriber` (`lines`, `text`, `sourceLines`) and `TranscriptionScheme` (general, vainakh, dagestan, tatar) read vocalised Arabic into Cyrillic by rules; `nonBreakingHyphen` is the joiner it writes. Pure Dart, no state. Moved from Zikro (originally Yalla's `dua_transliteration.dart`). Scheme display names stay in each app's localisation. The `general` scheme differs from Yalla's: soft «л», the alif of «Аллаһ» drops after a vowel («Бисми‑ллахи»), Arabic-Indic digits are ignored; the other schemes behave as in Yalla. Not breaking: nothing to change in apps that do not use it.

## 0.1.1

- Azkar: line breaks from the reading pass (`tool/azkar_lines.jsonl`), carried over from Zikro.

## 0.1.0

- Prayer times (tables of 310 places, adhan calculation, region method), azkar corpus and storage helpers moved here from Zikro.
