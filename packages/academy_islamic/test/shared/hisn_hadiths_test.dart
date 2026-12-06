import 'dart:convert';
import 'dart:io';

import 'package:academy_islamic/academy_islamic.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _read(String file) =>
    jsonDecode(File('assets/azkar/$file').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  final catalog = AzkarCatalog.fromJson(
    _read('azkar.json'),
    hisn: _read('hisn.json'),
  );
  Zikr dua(String key) => catalog.zikr(Zikr.hisnId(key));

  test('counters named by the hadith are set (owner, 2026-12-04)', () {
    expect(dua('126-1').repeats, 7);
    expect(dua('132-1').repeats, 100);
    expect(dua('132-2').repeats, 100);
    expect(
      dua('132-2').translation,
      startsWith('Нет божества, достойного поклонения'),
    );
  });

  test('the tawhid formula reads one way in every dua (owner, 2026-12-04)', () {
    final other = RegExp(
      r'[Нн]ет (бога|достойного поклонения), кроме одного|принадлежит владычество',
    );
    for (final zikr in catalog.all) {
      expect(zikr.translation, isNot(contains(other)), reason: '${zikr.id}');
    }
  });

  test('a Hisn dua carries its matn, translation and credit', () {
    final hadith = dua('3-1').hadith!;
    expect(hadith.arabic, startsWith('عَنْ حُذَيْفَةَ'));
    // Without the marks (their order differs between sources); the compiler's
    // gloss after the matn is cut off.
    expect(
      hadith.arabic!.replaceAll(RegExp('[ً-ٟ]'), ''),
      endsWith('النشور».'),
    );
    expect(hadith.translation, startsWith('Хузейфа'));
    expect(hadith.sourceExt, 'аль-Бухари 6312. Перевод: isnad.link');
  });

  test('a matn without a published translation has none', () {
    final hadith = dua('14-3').hadith!;
    expect(hadith.arabic, isNotNull);
    expect(hadith.translation, isNull);
    expect(hadith.sourceExt, isNot(contains('Перевод')));
  });

  test('a collection-only dua carries its matn too', () {
    expect(dua('30-13').hadith?.arabic, contains('الْبَرَاءِ'));
  });

  test("a scholar's wording says in its credit whose words it is", () {
    for (final key in ['49-2', '58-2', '59-2']) {
      expect(dua(key).hadith?.sourceExt, startsWith('Слова учёных, не хадис.'));
    }
    expect(
      dua('49-1').hadith?.sourceExt,
      startsWith('Слова аль-Хасана аль-Басри.'),
    );
  });

  test('a Quran dua has no matn', () {
    expect(dua('3-4').hadith, isNull);
  });

  test('a Quran dua whose reference names a hadith carries that matn', () {
    for (final key in ['38-3', '42-3', '47-1', '55-1', '90-1']) {
      expect(dua(key).hadith?.arabic, isNotNull, reason: key);
    }
    expect(dua('55-1').hadith!.translation, contains('Умм Саляма'));
    expect(dua('42-3').hadith!.translation, contains('Абу Зумайль'));
  });

  test('a translation found wrong is hidden together with its credit', () {
    const keys = [
      '12-2', '22-1', '30-9', '30-13', '36-2', '72-1', '98-1', '98-2',
      '131-1', '132-5', //
    ];
    for (final key in keys) {
      final hadith = dua(key).hadith!;
      expect(hadith.arabic, isNotNull, reason: key);
      expect(hadith.translation, isNull, reason: key);
      expect(hadith.sourceExt, isNot(contains('Перевод')), reason: key);
    }
  });

  test('a hidden translation is replaced only by a trusted publisher', () {
    for (final key in ['18-3', '21-4', '25-1', '26-11', '65-1']) {
      expect(
        dua(key).hadith!.sourceExt,
        matches(RegExp(r'Перевод: (asar-forum\.com|hadis\.uk)$')),
        reason: key,
      );
    }
    expect(dua('25-1').hadith!.translation, contains('благословение на Ибрахима'));
  });

  test('the matn matches what its translation says', () {
    expect(
      dua('26-7').hadith!.translation,
      contains('Что ты говоришь в молитве'),
    );
    expect(dua('26-3').hadith!.arabic, isNot(contains('\uFFFD')));
    expect(dua('82-1').hadith!.arabic, contains('بِنَاصِيَتِهَا'));
  });
}
