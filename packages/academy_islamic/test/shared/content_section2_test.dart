import 'dart:convert';
import 'dart:io';

import 'package:academy_islamic/academy_islamic.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _read(String file) =>
    jsonDecode(File('assets/azkar/$file').readAsStringSync())
        as Map<String, dynamic>;

String _bare(String text) =>
    text.replaceAll(RegExp('[ً-ٰٟۖ-ۭ]'), '');

/// The owner's decisions on section 2 of the review (Zikro
/// docs/tasks/2026-12-04-content-section2).
void main() {
  final catalog = AzkarCatalog.fromJson(
    _read('azkar.json'),
    hisn: _read('hisn.json'),
    words: _read('words.json'),
  );
  Zikr dua(String key) => catalog.zikr(Zikr.hisnId(key));

  test('no handwritten transliteration is left: the app generates it', () {
    expect(catalog.all.where((z) => z.transliteration != null), isEmpty);
  });

  test('nothing of our own stands inside an ayah', () {
    for (final id in [96, 147]) {
      expect(catalog.zikr(id).arabic, isNot(contains('(')));
      expect(catalog.zikr(id).translation, isNot(contains('(')));
    }
    expect(catalog.zikr(147).arabic, startsWith('وَاجْعَلْ'));
  });

  test('a card has no words its hadith lacks', () {
    for (final zikr in [catalog.zikr(138), dua('21-7'), dua('30-5')]) {
      expect(_bare(zikr.arabic), isNot(contains('إني أعوذ برضاك')));
      expect(_bare(zikr.arabic), isNot(contains('إنك خلقت')));
    }
    expect(_bare(catalog.zikr(152).arabic), contains('عدوا ولا حاسدا'));
  });

  test('the new moon dua is the wording of at-Tirmidhi 3451', () {
    final moon = dua('69-1');
    expect(_bare(moon.arabic), isNot(contains('الله أكبر')));
    expect(moon.translation, endsWith('Мой Господь и твой Господь — Аллах.'));
    expect(moon.wordGlosses, hasLength(ZikrWords.split(moon.arabic).length));
  });

  test('a matn has the words of its card', () {
    expect(_bare(catalog.zikr(120).hadith!.arabic!), contains('ونور صدري'));
    expect(_bare(dua('42-2').hadith!.arabic!), contains('ورسله'));
    expect(_bare(dua('28-1').hadith!.arabic!), contains('ويسره لي'));
    expect(dua('34-2').hadith!.sourceExt, startsWith('Абу Дауд 1427'));
    expect(dua('50-1').hadith!.arabic, contains('أُعِيذُكُمَا'));
  });

  test('every matn quote that opens is closed', () {
    for (final id in [103, 143]) {
      final matn = catalog.zikr(id).hadith!.arabic!;
      expect('«'.allMatches(matn), hasLength('»'.allMatches(matn).length));
    }
  });
}
