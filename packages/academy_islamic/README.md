# academy_islamic

Общие для приложений QuranAcademy (Zikro, Yalla) время намаза и корпус азкаров
и дуа. Исправления текстов, таблиц и расчёта делаются только здесь.

## Что внутри

- **Время намаза** — `PrayerTimesService`: место (геопозиция или город),
  опубликованные таблицы муфтиятов (`assets/prayer_tables`, 310 мест на 2026 год)
  и расчёт `adhan_dart` там, где таблицы нет. `prayerSnapshot` даёт времена дня и
  ближайший намаз, `resolvePrayerMethod` — метод по региону.
- **Азкары и дуа** — `AzkarCorpus.load` читает один каталог
  `assets/azkar/azkar.json` и пословные переводы `assets/azkar/words.json`.
  В каталоге 170 азкаров, 209 дуа в 55 главах «Дуа на все случаи жизни» и
  9 дуа в подборке перед сном. `DuaSection.group` группирует главы по темам.
  Для загрузки собственного снимка используйте
  `AzkarCatalog.fromJson(document, words: glosses)`. Сохранённые идентификаторы
  разрешаются через `AzkarCatalog.currentId`. Тексты хадисов и опубликованные
  переводы для `Zikr.hadith` хранятся в `tool/azkar_hadiths.jsonl` и
  `tool/dua_hadiths.jsonl`.
- **Транскрипция** — `ArabicTranscriber.lines/text(arabic, scheme)` читает
  арабский с огласовками в кириллицу по правилам четырёх традиций
  (`TranscriptionScheme`: общая, вайнахская, дагестанская, татарская).
  `lines` — для показа по строкам (пауза на конце каждой строки), `text` —
  сплошной текст (пауза только в самом конце). Заглавные — только в начале
  предложения. С `translation:` (перевод того же дуа, строка к строке) каждая
  строка получает знак своей строки перевода, а пометка читателю («(ثلاثاً
  وثلاثين)», «(٣٤)») показывается скобкой из перевода; без перевода она
  пропускается.
  Чистый Dart, без состояния; результат приложение кэширует само, названия
  схем — в своём ARB. Правила не проверены носителями; общая схема «собственная
  транслитерация корпуса, иначе генерация» — решение приложения. Заменяет
  `dua_transliteration.dart` в Yalla.
- **Хранение** — `KeyValueStore`, `PersistedNotifier`.

## Подключение

```yaml
academy_islamic:
  git:
    url: git@github.com:QuranAcademy-Apps/academy-ui.git
    path: packages/academy_islamic
    ref: <тег academy_islamic-vX.Y.Z>
```

Приложение со своим ключом хранения передаёт его: `PrayerTimesService(store,
key: 'yalla.today.prayer.v1', tables: …)`. Зикро использует ключ по умолчанию.
iOS и Android: разрешение «при использовании» на геопозицию
(`NSLocationWhenInUseUsageDescription`, `ACCESS_COARSE/FINE_LOCATION`).

## Данные

- Команда `python3 -I tool/import_azkar.py` собирает каталог из закреплённых
  версий [azkar-ios](https://github.com/AvocadoApps/azkar-ios)
  (GPL-3.0, `assets/azkar/LICENSE.azkar.txt`) и
  [dua-from-sunna](https://github.com/shakhbanov/dua-from-sunna)
  (Саид аль-Кахтани, лицензия в репозитории не указана, см. CHANGELOG 0.5.0).
  Для локальной сборки укажите `--db PATH` и `--dua-repo PATH`, для выгрузки
  аудио в каталог приложения добавьте `--audio-dir PATH`.
- Затем выполните `python3 -I tool/import_words.py`. Импортёр сверяет число
  ячеек в `tool/words_ru.tsv` с числом арабских слов каждого текста.
- Таблицы: `tool/prayer_tables/README.md`. Базовые российские таблицы
  покрывают 2026 год. Дополнительные календари Казахстана, ОАЭ, Кыргызстана,
  Сингапура и местные расчётные расписания Европы загружаются из отдельных
  индексов. Мировой расчётный каталог на 2026–2027 годы использует
  [GeoNames](https://www.geonames.org/export/) (CC BY 4.0),
  [Unicode CLDR](https://github.com/unicode-org/cldr-json) и
  [IANA tzdb](https://www.iana.org/time-zones).

## Проверка

```sh
flutter test
```
