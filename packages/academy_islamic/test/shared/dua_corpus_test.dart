import 'dart:convert';
import 'dart:io';

import 'package:academy_islamic/academy_islamic.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _DiskBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async => ByteData.sublistView(
    File(key.replaceFirst('packages/academy_islamic/', '')).readAsBytesSync(),
  );
}

void main() {
  test('the corpus carries «Дуа на все случаи жизни»', () async {
    final catalog = await AzkarCorpus.load(_DiskBundle());
    expect(catalog.chapters, hasLength(55));
    expect(catalog.chapters.first.progressKey, 'dua-3');
    expect(catalog.all.where((z) => z.isDua), hasLength(218));
    expect(catalog.zikr(50).audio, 'dua_inni_asbahtu_ushhiduka.mp3');
    final duas = [
      for (final chapter in catalog.chapters)
        for (final id in chapter.zikrIds) catalog.zikr(id),
    ];
    expect(duas, hasLength(209));
    expect(duas.every((z) => z.isDua && z.arabic.isNotEmpty), isTrue);
    expect(duas.every((z) => z.translation.isNotEmpty), isTrue);
    // Every chapter belongs to a theme; the themes keep the editorial order.
    final sections = DuaSection.group(catalog.chapters);
    expect(
      sections.fold<int>(0, (sum, s) => sum + s.$2.length),
      catalog.chapters.length,
    );
    expect(sections.first.$1, DuaSection.sleep);
  });

  test(
    '«Перед сном» and «После намаза» live only in their collections',
    () async {
      final catalog = await AzkarCorpus.load(_DiskBundle());
      expect(catalog.chapters.map((c) => c.id), isNot(contains(anyOf(27, 30))));

      final night = catalog.defaultIds(ZikrCategory.night);
      expect(night, [
        14, 21, 15, 16, 17, //
        103004, 103005, 103006, 103007, 103008, 103009, 103010, 8, 103012, //
        103013,
      ]);
      expect(catalog.categoriesOf(103004), [ZikrCategory.night]);
      expect(catalog.chapterOf(103004), isNull);
      // As-Sajda is not authentic: only al-Mulk is left of that entry.
      expect(catalog.zikr(103012).arabic, 'سُورَةُ الْمُلْكِ (٦٧)');
      expect(catalog.zikr(103012).translation, isNot(contains('Саджда')));

      final afterSalah = catalog.defaultIds(ZikrCategory.afterSalah);
      expect(afterSalah, hasLength(11));
      expect(afterSalah.last, 57);
      expect(catalog.zikr(26).repeats, 10);
    },
  );

  test('references name the ayat and each collection once', () async {
    final catalog = await AzkarCorpus.load(_DiskBundle());
    expect(catalog.zikr(14).sourceText, 'Коран: 2:255');
    expect(catalog.zikr(15).sourceText, 'Коран: 112:1–4');
    for (final zikr in catalog.all) {
      if (zikr.sourceCodes.contains('Quran')) {
        expect(zikr.sourceText, startsWith('Коран: '), reason: '${zikr.id}');
      }
      final text = zikr.sourceText ?? '';
      expect(text, isNot(matches(r'Коран \d')), reason: '${zikr.id}');
      final parts = text.split('; ');
      if (parts.any((p) => p.startsWith('ат-Тирмизи '))) {
        expect(
          parts.where((p) => p.startsWith('Сахих Сунан ат-Тирмизи')),
          isEmpty,
          reason: '${zikr.id}',
        );
      }
    }
    // 'Abd al-Baqi's numbers of Sahih Muslim, not another edition's.
    expect(catalog.zikr(103005).sourceText, contains('Муслим 2712'));
  });

  test('saved ids of merged azkar resolve to their replacement', () async {
    final catalog = await AzkarCorpus.load(_DiskBundle());
    final aliases = _document()['aliases'] as Map<String, dynamic>;
    expect(aliases, hasLength(33));
    for (final entry in aliases.entries) {
      final old = int.parse(entry.key);
      expect(catalog.maybe(old), isNull, reason: entry.key);
      expect(catalog.maybe(catalog.currentId(old)), isNotNull);
    }
    expect(catalog.currentId(103002), 14);
    expect(catalog.currentId(39), Zikr.duaId('17-4'));
    expect(catalog.zikr(catalog.currentId(39)).arabic, endsWith('وَعَدْتَهُ'));
  });

  test('the unified catalog retains both source records', () {
    final json = _document();
    expect(json['title'], 'Азкары и дуа');
    expect(json['duaTitle'], 'Дуа на все случаи жизни');
    final provenance = json['provenance'] as Map<String, dynamic>;
    expect(provenance['repository'], 'AvocadoApps/azkar-ios');
    expect(provenance['license'], contains('GPL-3.0'));
    final duas = provenance['duas'] as Map<String, dynamic>;
    expect(duas['author'], 'Саид аль-Кахтани');
    expect(duas['repository'], 'shakhbanov/dua-from-sunna');
    expect(duas['license'], contains('not specified'));
  });
}

Map<String, dynamic> _document() =>
    jsonDecode(File('assets/azkar/azkar.json').readAsStringSync())
        as Map<String, dynamic>;
