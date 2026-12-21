#!/usr/bin/env python3
"""Reproducible import of the Azkar corpus into `assets/azkar/azkar.json`.

Source: AvocadoApps/azkar-ios (formerly Jawziyya/azkar-ios), pinned commit.
The upstream LICENSE is GPL-3.0; see docs/decisions.md (licensing question).

Usage (from packages/academy_islamic):
  python3 -I tool/import_azkar.py                # download both pinned sources
  python3 -I tool/import_azkar.py --db azkar.db  # use a local copy (sha256 checked)
  python3 -I tool/import_azkar.py --dua-repo PATH  # pinned dua source checkout
  python3 -I tool/import_azkar.py --audio-dir ../../../Zikro/apps/zikro/assets/audio
                                                 # also write the recitations an app bundles
"""
import argparse
import hashlib
import json
import sqlite3
import sys
import tempfile
import urllib.request
from pathlib import Path

# `-I` leaves the script's folder off the path.
sys.path.insert(0, str(Path(__file__).resolve().parent))
from import_dua import dua_id, import_duas  # noqa: E402
from source_format import add_hadiths, add_references  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
PIN = 'a9fcf2d6ae033b874473673c37b740e5a974f637'
DATABASE_SHA256 = '7bd24de861293e319ac089498489132cabec711d47be78dbaaca6be728de98a3'
UPSTREAM = f'https://raw.githubusercontent.com/AvocadoApps/azkar-ios/{PIN}/'
OUTPUT = ROOT / 'assets/azkar/azkar.json'
LICENSE_OUTPUT = ROOT / 'assets/azkar/LICENSE.azkar.txt'

# Category order on the home screen.
CATEGORIES = ['morning', 'evening', 'after-salah', 'night', 'hundred-dua']

# Upstream ships these morning/evening azkar (ids 50-59) in `azkar` but in no
# group, so no app screen shows them. They are added to the groups here, in
# the order of the chapter «Слова поминания Аллаха утром и вечером».
# Each goes before the group's first Quran item (suras and Kursi
# stay last, as in upstream).
EXTRA_GROUP_AZKAR = {
    'morning': [55, 50, 52, 54, 57, 58, 59],
    'evening': [56, 51, 53, 54, 58, 59],
}

# Upstream azkar removed from a group. 10 («радыту би-Лляхи», hadith of
# al-Munaydhir, at-Tabarani) is said in the morning only.
DROP_GROUP_AZKAR = {'evening': [10]}

# One place per situation (Zikro, 2026-12-03). Appended to a collection after
# its own azkar; 1030xx are the «Перед сном» duas (Zikr.duaId),
# in book order, with az 8 where the book has it, so the closing dua stays last.
COLLECTION_EXTRA = {
    'night': [103004, 103005, 103006, 103007, 103008, 103009, 103010, 8, 103012, 103013],
    'after-salah': [57],
}
# The upstream group «other» («Важные азкары») is not imported. Three of its
# azkar are also in hundred-dua and stay there; the rest repeat a situation of
# the dua chapters and are left out: azkar id -> the dua that replaces it, so
# saved bookmarks follow.
MERGED_GROUP = 'other'
ALSO_IN_HUNDRED_DUA = [33, 36, 49]
MERGED_INTO_DUA = {
    28: '5-1', 29: '8-1', 30: '8-1', 31: '9-1', 32: '11-1', 34: '13-1',
    35: '15-2', 37: '17-1', 38: '17-2', 39: '17-4',
    40: '71-1', 41: '71-1', 42: '72-1', 43: '72-2', 44: '98-1', 45: '107-1',
    46: '99-1', 47: '83-1', 48: '70-1',
}


def digest(data):
    return hashlib.sha256(data).hexdigest()


def fetch(path):
    with urllib.request.urlopen(UPSTREAM + path) as response:
        return response.read()


def clean(value):
    if value is None:
        return None
    value = value.strip()
    return value or None

# Upstream breaks Arabic and translation into different
# numbers of lines for these azkar, which disables «Умный перенос» (one block
# per source line). Re-broken here so the lines match one to one. Only line
# breaks change: the words must stay identical (checked in `apply_line_fixes`).
LINE_FIXES = {
    8: {
        'translation': (
            "O Аллах, Знающий сокрытое и явное,\n"
            "Творец небес и земли,\n"
            "Господь и Владыка всего,\n"
            "свидетельствую, что нет достойного поклонения, кроме Тебя,\n"
            "прибегаю к Тебе от зла души своей,\n"
            "от зла и многобожия шайтана\n"
            "и от того, чтобы причинить зло самому себе\n"
            "или навлечь его на какого-нибудь мусульманина."
        ),
    },
    23: {
        'translation': (
            "Нет бога, кроме одного лишь Аллаха,\n"
            "у Которого нет сотоварища.\n"
            "Ему принадлежит власть, Ему — хвала,\n"
            "и Он всё может.\n\n"
            "О Аллах, никто не лишит того, что Ты даровал,\n"
            "и никто не дарует того, чего Ты лишил,\n"
            "и бесполезным пред Тобой окажется богатство обладающего богатством."
        ),
    },
    36: {
        'translation': 'О Аллах! Я прошу у Тебя добавления Твоего благодеяния!',
    },
    139: {
        # Merge the five Arabic lines into the two the translation has.
        'arabic': lambda t: (
            ' '.join(t.split('\n')[:3]) + '\n' + ' '.join(t.split('\n')[3:])
        ),
        'translation': (
            'О Аллах! Поистине, я прибегаю к Твоей защите от '
            'мерзких нравственных качеств и скверных желаний,\n'
            'от плохих дел и недугов.'
        ),
    },
    146: {
        'translation': (
            'Господь наш! Не делай нас искушением для тех, которые не веруют.\n'
            'Господь наш! Не делай нас искушением для людей несправедливых.'
        ),
    },
    149: {
        'translation': 'Господи! Спаси меня от несправедливых людей.',
    },
}


# Further line breaks from a reading pass over every dhikr (one JSON object per
# line: {"id", "field", "text"}); same rule, only breaks may change.
LINE_REVIEW = ROOT / 'tool/azkar_lines.jsonl'


def apply_line_fixes(azkar):
    by_id = {z['id']: z for z in azkar}
    fixes = {id: dict(fields) for id, fields in LINE_FIXES.items()}
    if LINE_REVIEW.exists():
        for line in LINE_REVIEW.read_text(encoding='utf-8').splitlines():
            if line.strip():
                item = json.loads(line)
                fixes.setdefault(item['id'], {})[item['field']] = item['text']
    for id, fields in fixes.items():
        for field, text in fields.items():
            old = by_id[id][field]
            if callable(text):
                text = text(old)
            assert ''.join(old.split()) == ''.join(text.split()), (id, field)
            by_id[id][field] = text


# Text corrections from the audit of the whole corpus (Zikro
# docs/tasks/2026-11-14-azkar-text-review): tashkeel, typos, translation
# errors. One JSON object per line: {"id", "field", "before", "after"}, applied
# after the line breaks; `before` must occur exactly once in the field.
TEXT_FIXES = ROOT / 'tool/azkar_text_fixes.jsonl'


def apply_text_fixes(azkar):
    by_id = {z['id']: z for z in azkar}
    for line in TEXT_FIXES.read_text(encoding='utf-8').splitlines():
        if not line.strip():
            continue
        fix = json.loads(line)
        if 'value' in fix:  # whole-field replacement (hadith, source, repeats)
            by_id[fix['id']][fix['field']] = fix['value']
            continue
        old = by_id[fix['id']][fix['field']]
        assert old.count(fix['before']) == 1, (fix['id'], fix['field'], fix['before'])
        by_id[fix['id']][fix['field']] = old.replace(fix['before'], fix['after'])


# Verse ends of the Quran azkar read as whole verses, as in the mushaf and in
# the dua chapters: «۝ N» (the number in Arabic-Indic digits, the verse's own
# number in the sura) closes the line that ends verse N. {id: {line index:
# verse}}; a basmala line carries none. The Quranic duas (1001+) and az 13 quote
# parts of verses inside a supplication and stay unnumbered.
VERSE_ENDS = {
    14: {8: 255},  # Ayat al-Kursi, 2:255
    15: {1: 1, 2: 2, 3: 3, 4: 4},  # al-Ikhlas, 112
    16: {1: 1, 2: 2, 3: 3, 4: 4, 5: 5},  # al-Falaq, 113
    17: {1: 1, 2: 2, 3: 3, 4: 4, 5: 5, 6: 6},  # an-Nas, 114
    21: {4: 285, 11: 286},  # end of al-Baqara, 2:285-286
}
_ARABIC_DIGITS = str.maketrans('0123456789', '٠١٢٣٤٥٦٧٨٩')


def number_verses(azkar):
    by_id = {z['id']: z for z in azkar}
    for id, ends in VERSE_ENDS.items():
        z = by_id[id]
        assert z['type'] == 'quran' and '۝' not in z['arabic'], id
        lines = z['arabic'].split('\n')
        assert max(ends) == len(lines) - 1, id  # the last line ends a verse
        for index, verse in ends.items():
            number = str(verse).translate(_ARABIC_DIGITS)
            lines[index] = f'{lines[index].rstrip()} ۝ {number}'
        z['arabic'] = '\n'.join(lines)


# Quotes of `fadail_ru` replaced whole (Zikro
# docs/tasks/2026-12-04-content-section2): old source -> (text, source).
FADAIL_REPLACED = {
    '«Фаваид», Ибн Каййим': (
        'Потребность раба в том, чтобы прибегать к защите этими двумя сурами '
        '(„аль-Фаляк“ и „ан-Нас“), больше, чем его потребность в дыхании, еде, '
        'питье и одежде.',
        '«Бадаи‘ аль-фаваид», Ибн Каййим',
    ),
}


def fix_fadail(fadail):
    by_source = {f['source']: f for f in fadail}
    for source, (text, new_source) in FADAIL_REPLACED.items():
        by_source[source].update(text=text, source=new_source)
    return fadail


def add_extra_azkar(groups, by_id):
    for group, drop in DROP_GROUP_AZKAR.items():
        assert set(drop) <= set(groups[group]), group
        groups[group] = [id for id in groups[group] if id not in drop]
    for group, extra in EXTRA_GROUP_AZKAR.items():
        ids = groups[group]
        assert not set(extra) & set(ids), group
        at = next((i for i, id in enumerate(ids) if by_id[id]['type'] == 'quran'), len(ids))
        groups[group] = ids[:at] + extra + ids[at:]


# Supplications that upstream lacks, added from the Quran and authentic hadith
# (Zikro docs/tasks/2026-11-14-azkar-text-review/asar-candidates.md). One
# complete dhikr per line, ids from EXTRA_ID_BASE so they never meet upstream
# ids; appended to EXTRA_GROUP in file order.
EXTRA_AZKAR = ROOT / 'tool/azkar_extra.jsonl'
EXTRA_ID_BASE = 1001
EXTRA_GROUP = 'hundred-dua'


def add_own_azkar(azkar, groups):
    extra = [
        json.loads(line)
        for line in EXTRA_AZKAR.read_text(encoding='utf-8').splitlines()
        if line.strip()
    ]
    known = {z['id'] for z in azkar}
    for z in extra:
        assert z['id'] >= EXTRA_ID_BASE and z['id'] not in known, z['id']
        known.add(z['id'])
    azkar.extend(extra)
    groups[EXTRA_GROUP] = groups[EXTRA_GROUP] + [z['id'] for z in extra]


def arrange(azkar, groups):
    """(azkar, dropped id -> replacing dua id); updates `groups`."""
    merged = groups.pop(MERGED_GROUP)
    assert sorted(merged) == sorted([*MERGED_INTO_DUA, *ALSO_IN_HUNDRED_DUA]), merged
    assert set(ALSO_IN_HUNDRED_DUA) <= set(groups['hundred-dua'])
    for group, extra in COLLECTION_EXTRA.items():
        assert not set(extra) & set(groups[group]), group
        groups[group] = groups[group] + extra
    used = {id for ids in groups.values() for id in ids}
    assert not used & set(MERGED_INTO_DUA), used & set(MERGED_INTO_DUA)
    aliases = {str(id): dua_id(key) for id, key in MERGED_INTO_DUA.items()}
    return [z for z in azkar if z['id'] not in MERGED_INTO_DUA], aliases


def load(database):
    db = sqlite3.connect(database)
    db.row_factory = sqlite3.Row
    hadith = {
        row['id']: {
            'arabic': clean(row['text']),
            'translation': clean(row['translation_ru']),
            'source': clean(row['source']),
            'sourceExt': clean(row['source_ext'].strip("'")),
        }
        for row in db.execute('select * from ahadith')
    }
    azkar = []
    for row in db.execute(
        'select a.id, a.repeats, a.source, a.text, a.hadith, a.type, '
        'r.title, r.text as translation, r.benefits, r.notes, '
        'au.link as audio '
        'from azkar a join azkar_ru r on r.id = a.id '
        'left join audios au on au.id = a.audio_id order by a.id'
    ):
        record = {
            'id': row['id'],
            'repeats': row['repeats'] or 1,
            'type': row['type'] or 'hadith',
            'source': clean(row['source']),
            'title': clean(row['title']),
            'arabic': clean(row['text']),
            'translation': clean(row['translation']),
            'benefits': clean(row['benefits']),
            'notes': clean(row['notes']),
            'audio': clean(row['audio']),
        }
        if row['hadith'] in hadith:
            record['hadith'] = hadith[row['hadith']]
        azkar.append({k: v for k, v in record.items() if v is not None})
    apply_line_fixes(azkar)
    apply_text_fixes(azkar)
    number_verses(azkar)
    groups = {}
    for row in db.execute(
        'select "group", azkar_id from "azkar+azkar_group" order by "group", "order"'
    ):
        groups.setdefault(row['group'], []).append(row['azkar_id'])
    add_extra_azkar(groups, {z['id']: z for z in azkar})
    add_own_azkar(azkar, groups)
    azkar, aliases = arrange(azkar, groups)
    add_references(azkar)
    add_hadiths(azkar)
    fadail = fix_fadail([
        {'text': clean(row['text']), 'source': clean(row['source'])}
        for row in db.execute('select * from fadail_ru order by id')
    ])
    return azkar, groups, fadail, aliases


def validate(document):
    ids = {z['id'] for z in document['azkar']}
    assert len(ids) == len(document['azkar'])
    duas = [d for c in document['chapters'] for d in c['duas']] + document['collectionDuas']
    ids.update(dua_id(dua['id']) for dua in duas)
    assert len(ids) == len(document['azkar']) + len(duas)
    assert set(document['aliases'].values()) <= ids
    assert not ids.intersection(map(int, document['aliases']))
    for z in [*document['azkar'], *duas]:
        assert z.get('arabic') and z.get('translation'), z['id']
        assert z['repeats'] >= 1
    for category in document['categories']:
        assert category['azkarIds'], category['id']
        assert set(category['azkarIds']) <= ids, category['id']
    assert [c['id'] for c in document['categories']] == CATEGORIES


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--db', type=Path)
    parser.add_argument('--dua-repo', type=Path)
    parser.add_argument('--audio-dir', type=Path)
    args = parser.parse_args()
    data = args.db.read_bytes() if args.db else fetch('Azkar/Resources/azkar.db')
    assert digest(data) == DATABASE_SHA256, 'Unexpected upstream database'
    license_path = args.db.resolve().parents[2] / 'LICENSE' if args.db else None
    license_text = license_path.read_bytes() if license_path and license_path.is_file() else fetch('LICENSE')
    with tempfile.TemporaryDirectory() as temp:
        database = Path(temp) / 'azkar.db'
        database.write_bytes(data)
        azkar, groups, fadail, aliases = load(database)
    duas = import_duas(args.dua_repo)
    # The additional morning/evening recordings have a separate upstream prefix.
    audio = {}
    for record in azkar:
        if name := record.get('audio'):
            if 50 <= record['id'] <= 59:
                record['audio'] = 'dua_' + name.split('_', 1)[1]
            audio[name] = record['audio']
    document = {
        'version': 1,
        'title': 'Азкары и дуа',
        'duaTitle': 'Дуа на все случаи жизни',
        'provenance': {
            'repository': 'AvocadoApps/azkar-ios',
            'commit': PIN,
            'path': 'Azkar/Resources/azkar.db',
            'databaseSha256': DATABASE_SHA256,
            'license': 'GPL-3.0 (see LICENSE.azkar.txt)',
            'credits': 'https://azkar.ru',
            'duas': duas['provenance'],
        },
        'categories': [{'id': c, 'azkarIds': groups[c]} for c in CATEGORIES],
        'azkar': azkar,
        'fadail': fadail,
        'chapters': duas['chapters'],
        'collectionDuas': duas['collectionDuas'],
        'aliases': {**aliases, **duas['aliases']},
    }
    validate(document)
    if args.audio_dir:
        args.audio_dir.mkdir(parents=True, exist_ok=True)
    for name in audio if args.audio_dir else []:
        local = args.db.parent / 'Audios' / name if args.db else None
        data = (
            local.read_bytes()
            if local and local.exists()
            else fetch(f'Azkar/Resources/Audios/{name}')
        )
        (args.audio_dir / audio[name]).write_bytes(data)
    OUTPUT.write_text(
        json.dumps(document, ensure_ascii=False, indent=1) + '\n', encoding='utf-8'
    )
    LICENSE_OUTPUT.write_bytes(license_text)
    print(f'Wrote {len(azkar)} azkar, {len(groups)} groups, {len(audio)} audio -> {OUTPUT}')


if __name__ == '__main__':
    main()
