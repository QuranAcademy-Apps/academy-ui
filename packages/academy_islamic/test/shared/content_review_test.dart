import 'dart:convert';
import 'dart:io';

import 'package:academy_islamic/academy_islamic.dart';
import 'package:flutter_test/flutter_test.dart';


Map<String, dynamic> _read(String file) =>
    jsonDecode(File('assets/azkar/$file').readAsStringSync())
        as Map<String, dynamic>;

String _bare(String text) => text.replaceAll(RegExp('[ً-ْٰ]'), '');

void main() {
  final catalog = AzkarCatalog.fromJson(
    _read('azkar.json'),
    hisn: _read('hisn.json'),
    words: _read('words.json'),
  );
  Zikr dua(String key) => catalog.zikr(Zikr.hisnId(key));

  test('the matn of az 5 and 20 ends the morning and evening as the cards do', () {
    for (final id in [5, 20]) {
      final zikr = catalog.zikr(id);
      final matn = _bare(zikr.hadith!.arabic!);
      final morning = matn.indexOf('النشور');
      final evening = matn.indexOf('المصير');
      expect(morning, isNonNegative, reason: '$id');
      expect(evening, greaterThan(morning), reason: '$id');
      expect(zikr.hadith!.sourceExt, endsWith('asar-forum.com'), reason: '$id');
    }
  });

  test('counters follow the matn', () {
    expect(catalog.zikr(112).repeats, 10);
    expect(catalog.zikr(127).repeats, 3);
  });

  test('az 80 has only the words of its hadith', () {
    final zikr = catalog.zikr(80);
    expect(_bare(zikr.arabic), isNot(contains('وارفعني')));
    expect(zikr.translation, isNot(contains('возвысь')));
    expect(zikr.wordGlosses!.last, isNot(contains('возвысь')));
  });

  test('a matn tells the same event as its card', () {
    expect(_bare(dua('123-1').hadith!.arabic!), contains('ابن عمر'));
    expect(_bare(dua('129-1').hadith!.arabic!), contains('تقبل'));
  });

  test('the word for debt is not vowelled as religion', () {
    for (final zikr in [catalog.zikr(121), dua('30-9')]) {
      final religion = RegExp('\u0627\u0644\u062F[\u0651]?\u0650[\u0651]?\u064A\u0646\u064E');
      expect(zikr.hadith!.arabic, isNot(matches(religion)));
    }
  });
}
