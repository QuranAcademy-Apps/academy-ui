import 'dart:convert';
import 'dart:io';

import 'package:academy_islamic/academy_islamic.dart';
import 'package:academy_islamic/src/prayer/packed_prayer_table.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'every bundled day matches the source JSON, including midnight carry',
    () async {
      const root = 'assets/prayer_tables';
      final files = Directory('$root/cities')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.json'))
          .map((f) => f.path)
          .toSet();
      expect(files, isNotEmpty);
      final source = AssetPrayerTableSource(rootBundle);
      for (final place in await source.loadIndex()) {
        if (place.calculation != null) continue;
        final path = '$root/${place.file}';
        expect(files.remove(path), isTrue, reason: path);
        final json =
            jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
        final original = PrayerTable.fromJson(place, json);
        final loaded = await source.loadTable(place);
        expect(loaded, isNotNull, reason: path);
        for (var day = 0; day < place.days; day++) {
          final date = place.start.add(Duration(days: day));
          final expected = original.day(date)!;
          final actual = loaded!.day(date)!;
          if (!mapEquals(expected, actual)) {
            fail('$path $date: expected $expected, got $actual');
          }
        }
      }
      expect(files, isEmpty);
    },
  );

  test('rejects truncated tables, invalid minutes and surplus data', () {
    for (final data in [
      ByteData(11),
      ByteData(12)..setUint8(1, 6),
      ByteData(13),
    ]) {
      expect(() => unpackPrayerMinutes(data, 1), throwsFormatException);
    }
    final twoDays = ByteData(15);
    for (var i = 0; i < 12; i += 2) {
      twoDays.setUint8(i, 10);
    }
    expect(unpackPrayerMinutes(twoDays, 2), [
      ...List.filled(6, 10),
      ...List.filled(6, 7),
    ]);
    expect(
      () => unpackPrayerMinutes(ByteData.sublistView(twoDays, 0, 14), 2),
      throwsFormatException,
    );
    twoDays.setUint8(14, 128);
    expect(() => unpackPrayerMinutes(twoDays, 2), throwsFormatException);
  });
}
