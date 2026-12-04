"""One way to write a reference, for the Hisn and the azkar alike.

`tool/muslim_numbers.tsv` maps numbers of Sahih Muslim as the upstream writes
them (it mixes two editions) to 'Abd al-Baqi's. `tool/azkar_references.tsv`
gives azkar the reference the app shows instead of bare collection codes.
`tool/azkar_hadiths.jsonl` and `tool/hisn_hadiths.jsonl` give azkar and Hisn
duas the hadith itself: the matn, and a published translation where one
exists, never our own.
"""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MUSLIM_NUMBERS = ROOT / 'tool/muslim_numbers.tsv'
AZKAR_REFERENCES = ROOT / 'tool/azkar_references.tsv'
AZKAR_HADITHS = ROOT / 'tool/azkar_hadiths.jsonl'
HISN_HADITHS = ROOT / 'tool/hisn_hadiths.jsonl'

_SPELLINGS = [
    (r"ан-Наса['‘’]и", 'ан-Насаи'),
    (r'Сахих аль-[Дд]жами‘(?: ас-сагир)?', 'Сахих аль-джами‘'),
    (r'Сахих ат-таргиб ва-т-тархиб', 'Сахих ат-таргиб'),
    (r'Аль-Адаб аль-муфрад', 'аль-Адаб аль-муфрад'),
    (r'Сахих аль-Адаб', 'Сахих аль-адаб'),
    (r'Сахих аль-Калим', 'Сахих аль-калим'),
    (r'‘Амаль аль-йаум ва-ль-лейля', '‘Амаль аль-йаум'),
    (r'Сахих Сунан Абу Дауд', 'Сахих Сунан Аби Дауд'),
    (r'\bКоран (\d)', r'Коран: \1'),
]
# Albani's edition of a Sunan, by the name of the collection it repeats.
_EDITIONS = {
    'Сахих Сунан ат-Тирмизи': 'ат-Тирмизи',
    'Сахих Сунан Аби Дауд': 'Абу Дауд',
    'Сахих Сунан Ибн Маджа': 'Ибн Маджа',
    'Сахих Ибн Маджа': 'Ибн Маджа',
    'Сахих Сунан ан-Насаи': 'ан-Насаи',
}
_MUSLIM = re.compile(r'Муслим (\d+(?:, \d+)*)')


def spelled(text):
    for pattern, replacement in _SPELLINGS:
        text = re.sub(pattern, replacement, text)
    return text


def without_repeats(source):
    """Drops an edition of a collection the reference already names."""
    parts = [part.strip() for part in source.split(';') if part.strip()]
    kept = []
    for part in parts:
        edition = next((e for e in _EDITIONS if part.startswith(e + ' ')), None)
        if edition is None:
            kept.append(part)
            continue
        collection = _EDITIONS[edition]
        if any(other.startswith(collection + ' ') for other in parts):
            continue
        # al-Tirmidhi's numbers are the same in Albani's edition, others not.
        if collection == 'ат-Тирмизи':
            part = collection + part[len(edition):]
        kept.append(part)
    # «Муслим 780; Муслим 2691» is one collection with two numbers.
    muslim = [p.removeprefix('Муслим ') for p in kept if p.startswith('Муслим ')]
    if len(muslim) > 1:
        first = next(i for i, p in enumerate(kept) if p.startswith('Муслим '))
        kept[first] = 'Муслим ' + ', '.join(muslim)
        kept = [p for i, p in enumerate(kept)
                if i == first or not p.startswith('Муслим ')]
    return '; '.join(dict.fromkeys(kept))


def read_table(path):
    rows = {}
    for line in path.read_text(encoding='utf-8').splitlines():
        if line.strip() and not line.startswith('#'):
            id, value = line.split('\t')
            rows[id] = value
    return rows


def renumbered(text, numbers):
    return _MUSLIM.sub(
        lambda m: f'Муслим {numbers.get(m[1], m[1])}', text,
    )


def unify_duas(duas):
    """Rewrites the references of Hisn duas in place."""
    numbers = read_table(MUSLIM_NUMBERS)
    for dua in duas:
        for field in ('source', 'narration', 'note'):
            if field in dua:
                dua[field] = renumbered(spelled(dua[field]), numbers)
        if 'source' in dua:
            dua['source'] = without_repeats(dua['source'])


def add_references(azkar):
    references = read_table(AZKAR_REFERENCES)
    for record in azkar:
        reference = references.pop(str(record['id']), None)
        if reference:
            record['reference'] = reference
        hadith = record.get('hadith')
        if hadith and hadith.get('sourceExt'):
            # «3529 (48/160)»: the book and page of one reader, not a number.
            hadith['sourceExt'] = re.sub(r'\s*\(\d+/\d+\)$', '', hadith['sourceExt'])
    assert not references, f'references of unknown azkar: {sorted(references)}'


def add_hadiths(records, table=AZKAR_HADITHS):
    """Fields of `table` go on top of the upstream hadith, if any.

    A null field removes the value: a translation found wrong is not shown.
    """
    rows = {}
    for line in table.read_text(encoding='utf-8').splitlines():
        if line.strip():
            row = json.loads(line)
            rows[row.pop('id')] = row
    for record in records:
        fields = rows.pop(record['id'], None)
        if fields:
            merged = {**(record.get('hadith') or {}), **fields}
            record['hadith'] = {k: v for k, v in merged.items() if v is not None}
    assert not rows, f'hadiths of unknown azkar: {sorted(rows)}'
