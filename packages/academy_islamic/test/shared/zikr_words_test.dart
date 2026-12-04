import 'package:academy_islamic/academy_islamic.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_catalog.dart';

void main() {
  test('split joins marks to the previous word', () {
    expect(ZikrWords.split('بِسْمِ\nاللَّهِ ۝ ١'), ['بِسْمِ', 'اللَّهِ ۝ ١']);
  });

  test('every dhikr lines up into phrases for smart wrap', () {
    for (final zikr in loadTestCatalog().all) {
      expect(zikr.phrases, isNotNull, reason: 'dhikr ${zikr.id}');
    }
  });

  test('phrases pair each line with its translation and transliteration', () {
    final catalog = loadTestCatalog();
    final phrases = catalog.zikr(1).phrases!;
    expect(phrases, hasLength(9));
    expect(phrases.first.transliteration, isNotEmpty);
    // Source lines that do not line up fall back to running text.
    expect(
      Zikr(id: 0, repeats: 1, arabic: 'أ\nب', translation: 'один').phrases,
      isNull,
    );
  });

  test('daily collections are in the corpus', () {
    final catalog = loadTestCatalog();
    expect(catalog.defaultIds(ZikrCategory.morning), hasLength(24));
    expect(catalog.defaultIds(ZikrCategory.evening), hasLength(21));
    expect(catalog.defaultIds(ZikrCategory.hundredDua), hasLength(137));
  });

  test('hadith proofs match the collection and count', () {
    final catalog = loadTestCatalog();
    expect(catalog.zikr(3).hadith?.sourceExt, '2692');
    final radhitu = catalog.zikr(10);
    expect(radhitu.repeats, 1);
    expect(radhitu.sourceCodes, ['Tabarani']);
    expect(radhitu.hadith?.arabic, contains('إِذَا أَصْبَحَ'));
    expect(catalog.defaultIds(ZikrCategory.morning), contains(10));
    expect(catalog.defaultIds(ZikrCategory.evening), isNot(contains(10)));
  });

  test('sources match the wording of the dhikr they are given for', () {
    final catalog = loadTestCatalog();
    // Ibn Umar's dua (Abu Dawud 5074, Ibn Majah 3871), not Abbas's hadith.
    expect(catalog.zikr(7).sourceCodes, ['AbuDaud', 'IbnMajah', 'Ahmad']);
    expect(catalog.zikr(7).hadith?.arabic, contains('ابنِ عُمَرَ'));
    // «asbahtu ushhiduka» is Abu Dawud 5069; Tirmidhi's is the plural form.
    expect(catalog.zikr(50).sourceCodes, ['AbuDaud']);
    expect(catalog.zikr(51).sourceCodes, ['AbuDaud']);
    // The wording without «karim» is Ibn Majah 3850.
    expect(catalog.zikr(49).sourceCodes, ['Tirmidhi', 'IbnMajah']);
    expect(catalog.zikr(12).hadith?.sourceExt, '2726');
  });

  test('own supplications follow the upstream hundred dua', () {
    final catalog = loadTestCatalog();
    final ids = catalog.defaultIds(ZikrCategory.hundredDua);
    // Upstream's 100 first, then tool/azkar_extra.jsonl in file order.
    expect(ids.skip(100), [for (var id = 1001; id <= 1037; id++) id]);
    final quran = catalog.zikr(1001);
    expect(quran.type, ZikrType.quran);
    expect(quran.sourceCodes, ['Quran']);
    expect(quran.notes, contains('40:7–9'));
    expect(catalog.zikr(1029).sourceCodes, ['Ahmad', 'Nasai']);
  });

  test('morning and evening hold every upstream dawn/dusk dhikr', () {
    final catalog = loadTestCatalog();
    final morning = catalog.defaultIds(ZikrCategory.morning);
    final evening = catalog.defaultIds(ZikrCategory.evening);
    // Upstream leaves ids 50-59 out of its groups; the importer adds them.
    expect(morning, containsAll([50, 52, 54, 55, 57, 58, 59]));
    expect(evening, containsAll([51, 53, 54, 56, 58, 59]));
    // Suras and Ayat al-Kursi stay last.
    expect(morning.last, 14);
    expect(evening.last, 14);
    expect(morning.toSet(), hasLength(morning.length));
    expect(evening.toSet(), hasLength(evening.length));
  });
}
