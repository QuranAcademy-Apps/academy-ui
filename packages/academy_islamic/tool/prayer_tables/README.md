# prayer_tables tools

After any schedule import, run from the package directory:

```sh
python3 tool/pack_prayer_tables.py
python3 tool/pack_prayer_tables.py --check
flutter test test/core/services/packed_prayer_table_test.dart
```

Keep both `assets/prayer_tables/cities/*.json` and `packed/*.bin` in Git.
Only the latter ship alongside the indices. The first six values are
little-endian uint16 minutes. For each following value, read three bits
least significant bit first. Codes 0–6 add −3 to +3 minutes to yesterday's
same event. Code 7 is followed by a full 16-bit minute. Read exactly six
events per indexed day and zero-pad the last byte. Never reorder events.

Tools and history for `tool/prayer_tables/sources/namaz-times-cities-2026.json`.
Format, sources, repair rules: [docs/features/prayer-tables.md](../../../../docs/features/prayer-tables.md).

- `check_tables.py` — validates the file (structure, counts, dates, `HH:MM`,
  `dataKind`); lists steps > 6 min and unordered days as warnings. Never edits.
  `python3 -I tool/prayer_tables/check_tables.py`
- `crawl_calculated.py` — downloads the calculated tables (run from a scratch
  directory, see its docstring).
- `sources/` — hand transcriptions that exist nowhere else as text:
  `ufa_cdum_hijri1448.txt` (Ufa, 16 Jun – 31 Dec 2026, from the CDUM month
  images), `ingushetia_jan-jul_dec.txt` and `ingushetia_oct-nov.txt` (perpetual
  calendar from the Muftiate's Telegram channel; Aug–Sep were taken from the
  earlier file). Format: `M <start date or month>` then six times per day.
- `logs/all-repairs.json` — every changed cell (city, prayer, date, was → now,
  kind). `logs/provenance-internal.json` — original source name/url/hash and
  basis of every calculated or unverified place. Internal; not for the app.

Not reproducible from this folder: the one-off conversions of the Tatarstan
xlsx/CSV, the Dagestan JSON (+ second copy), the DUM-KBR table, the Nizhny
Novgorod PDF and the repair passes were interactive and their scripts were not
saved. Their sources and rules are in the doc above and every changed cell is
in `logs/all-repairs.json`. Working copies and all intermediate downloads are in
the git-ignored `.artifacts/prayer-times/`.
