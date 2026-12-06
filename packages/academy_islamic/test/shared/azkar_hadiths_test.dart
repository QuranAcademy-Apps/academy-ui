import 'package:flutter_test/flutter_test.dart';

import '../support/test_catalog.dart';

void main() {
  final catalog = loadTestCatalog();

  test('a hadith dhikr carries its matn and a numbered source', () {
    final zikr = catalog.zikr(22);
    expect(zikr.sourceText, 'Муслим 591');
    expect(zikr.hadith!.arabic, startsWith('عَنْ ثَوْبَانَ'));
    expect(zikr.hadith!.translation, startsWith('Сообщается, что Саубан'));
    expect(zikr.hadith!.sourceExt, 'Муслим 591. Перевод: isnad.link');
  });

  test('a matn without a published translation has none', () {
    final zikr = catalog.zikr(98);
    expect(zikr.hadith!.arabic, contains('أَحْسَنْتَ'));
    expect(zikr.hadith!.translation, isNull);
  });

  test('the matn number replaces the upstream one', () {
    final zikr = catalog.zikr(9);
    expect(zikr.hadith!.sourceExt, '15360');
    expect(zikr.hadith!.arabic, isNotNull);
  });

  test('the translation of another hadith is not shown', () {
    expect(
      catalog.zikr(60).hadith!.translation,
      contains('Что ты говоришь в молитве'),
    );
  });

  test('a translation found wrong is hidden together with its credit', () {
    for (final id in [33, 103, 121, 143]) {
      final hadith = catalog.zikr(id).hadith!;
      expect(hadith.arabic, isNotNull, reason: '$id');
      expect(hadith.translation, isNull, reason: '$id');
      expect(hadith.sourceExt ?? '', isNot(contains('Перевод')), reason: '$id');
    }
  });

  test('a hidden translation is replaced only by a trusted publisher', () {
    expect(
      catalog.zikr(85).hadith!.sourceExt,
      matches(RegExp(r'Перевод: (asar-forum\.com|hadis\.uk)$')),
    );
  });

  test('a translation fixed by the owner is shown', () {
    String text(int id) => catalog.zikr(id).hadith!.translation!;
    for (final id in [4, 19]) {
      expect(text(id), contains('Он над каждой вещью мощен'), reason: '$id');
      expect(text(id), contains('мучений в огне'), reason: '$id');
      expect(text(id), contains('А утром он говорил'), reason: '$id');
    }
    expect(text(6), contains('Слышащий, Знающий'));
    expect(text(12), contains('по весу трона Его'));
    expect(text(2), contains('Который над каждой вещью мощен'));
    expect(catalog.zikr(71).translation, contains('над каждой вещью мощен'));
  });

  test('footnote marks of the publisher are not carried over', () {
    for (final zikr in catalog.all) {
      expect(
        zikr.hadith?.translation ?? '',
        isNot(matches(RegExp(r'\(\*+\)|\[\d+\]'))),
        reason: '${zikr.id}',
      );
    }
  });

  test('no matn or translation is garbled', () {
    for (final zikr in catalog.all) {
      final text = '${zikr.hadith?.arabic} ${zikr.hadith?.translation}';
      expect(text, isNot(matches(RegExp(r'\uFFFD|&[a-z]+;'))), reason: '${zikr.id}');
    }
  });
}
