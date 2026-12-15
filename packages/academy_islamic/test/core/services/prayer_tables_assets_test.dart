import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:academy_islamic/academy_islamic.dart';

/// The bundled tables, as the app reads them (`tool/prayer_tables` builds them).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final source = AssetPrayerTableSource(rootBundle);

  test('the index lists unique places with plausible coordinates', () async {
    final places = await source.loadIndex();
    expect(places.length, greaterThan(300));
    expect(places.map((p) => p.id).toSet().length, places.length);
    final files = places.where((p) => p.calculation == null).map((p) => p.file);
    expect(files.toSet().length, files.length);
    for (final place in places) {
      expect(
        place.location.latitude,
        inInclusiveRange(-90.0, 90.0),
        reason: place.name,
      );
      expect(
        place.location.longitude,
        inInclusiveRange(-180.0, 180.0),
        reason: place.name,
      );
      expect(place.days, inInclusiveRange(30, 731), reason: place.name);
    }
  });

  test(
    'each schedule loads and its boundary days have ordered times',
    () async {
      final places = await source.loadIndex();
      for (final place in places) {
        final table = await source.loadTable(place);
        expect(table, isNotNull, reason: place.name);
        final first = table!.day(place.start)!;
        expect(first.length, DayMoment.values.length, reason: place.name);
        final last = table.day(
          place.start.add(Duration(days: place.days - 1)),
        )!;
        expect(
          last[DayMoment.fajr]!.isBefore(last[DayMoment.isha]!),
          isTrue,
          reason: place.name,
        );
        expect(table.day(place.start.add(Duration(days: place.days))), isNull);
      }
    },
  );

  test('Kazan matches the published table of DUM RT', () async {
    final places = await source.loadIndex();
    final kazan = places.firstWhere((p) => p.name == 'Казань');
    expect(kazan.kind, PrayerTableKind.official);
    final day = (await source.loadTable(kazan))!.day(DateTime(2026, 1, 1))!;
    String hm(DayMoment m) =>
        '${day[m]!.hour.toString().padLeft(2, '0')}:${day[m]!.minute.toString().padLeft(2, '0')}';
    expect(
      [for (final m in DayMoment.values) hm(m)],
      ['05:53', '08:14', '12:00', '13:34', '15:22', '17:19'],
    );
  });

  test('«Магас 1» is a second timetable next to the Muftiate one', () async {
    final places = await source.loadIndex();
    final main = places.firstWhere((p) => p.name == 'Магас');
    final second = places.firstWhere((p) => p.name == 'Магас 1');
    expect(second.variantOf, main.id);
    expect(second.kind, PrayerTableKind.calculated);
    final repository = PrayerTablesRepository(source);
    await repository.load();
    expect(repository.nearest(second.location)?.id, main.id);
    final day = (await source.loadTable(second))!.day(DateTime(2026, 12, 6))!;
    expect(
      [for (final m in DayMoment.values) day[m]!.hour * 60 + day[m]!.minute],
      [346, 440, 718, 847, 986, 1071],
    );
  });

  test('every place says where it is; a second timetable shares it', () async {
    final places = await source.loadIndex();
    expect(
      places.every((p) => p.country.isNotEmpty && p.region.isNotEmpty),
      isTrue,
    );
    PrayerTablePlace named(String name) =>
        places.firstWhere((p) => p.name == name);
    expect(named('Грозный').region, 'Чечня');
    expect(named('Агрыз').region, 'Татарстан');
    expect(named('Агрыз 1').region, 'Татарстан');
  });

  test(
    'Riyadh uses the city clock and does not replace automatic calculation',
    () async {
      final places = await source.loadIndex();
      final riyadh = places.firstWhere((p) => p.id == 'geonames-108410');
      final date = DateTime(2027, 1, 15);
      final table = (await source.loadTable(riyadh))!;
      final noon = table.day(date)![DayMoment.dhuhr]!;
      expect(noon.year, date.year);
      expect(noon.day, date.day);
      expect(noon.hour, 12);
      final repository = PrayerTablesRepository(source);
      await repository.load();
      expect(repository.nearest(riyadh.location), isNull);
    },
  );

  test('polar summer and winter calculations return ordered times', () async {
    final places = await source.loadIndex();
    final dudinka = places.firstWhere((p) => p.name == 'Дудинка');
    final table = (await source.loadTable(dudinka))!;
    for (final date in [DateTime(2026, 6, 21), DateTime(2027, 12, 31)]) {
      final times = table.day(date)!.values.toList();
      expect(
        times.last.difference(times.first),
        lessThan(const Duration(days: 1)),
      );
      for (var index = 1; index < times.length; index++) {
        expect(times[index].isBefore(times[index - 1]), isFalse);
      }
    }
  });

  test(
    'Anadyr uses the requested city date and twilight stays ordered',
    () async {
      final places = await source.loadIndex();
      final anadyr = places.firstWhere((p) => p.name == 'Анадырь');
      final table = (await source.loadTable(anadyr))!;
      final date = DateTime(2027, 12, 4);
      final times = table.day(date)!;
      final noon = times[DayMoment.dhuhr]!;
      expect(DateTime(noon.year, noon.month, noon.day), date);
      expect(
        times[DayMoment.fajr]!.isBefore(times[DayMoment.sunrise]!),
        isTrue,
      );
      expect(
        times[DayMoment.maghrib]!.isBefore(times[DayMoment.isha]!),
        isTrue,
      );
    },
  );

  test(
    'world calendars use the city offset on each side of a DST change',
    () async {
      final places = await source.loadIndex();
      expect(places.length, greaterThan(30000));
      final newYork = places.firstWhere(
        (place) => place.id == 'geonames-5128581',
      );
      final london = places.firstWhere(
        (place) => place.id == 'geonames-2643743',
      );
      final newYorkClock = newYork.calculation!;
      final londonClock = london.calculation!;
      expect(
        newYorkClock.offsetAt(DateTime.utc(2027, 3, 14, 6, 59)).inHours,
        -5,
      );
      expect(newYorkClock.offsetAt(DateTime.utc(2027, 3, 14, 7)).inHours, -4);
      expect(londonClock.offsetAt(DateTime.utc(2027, 3, 28, 0, 59)).inHours, 0);
      expect(londonClock.offsetAt(DateTime.utc(2027, 3, 28, 1)).inHours, 1);
      final table = (await source.loadTable(newYork))!;
      final before = table.day(DateTime(2027, 3, 13))![DayMoment.dhuhr]!;
      final after = table.day(DateTime(2027, 3, 14))![DayMoment.dhuhr]!;
      expect(after.hour, before.hour + 1);
    },
  );

  test('twilight estimates fit the prayer day near the date line', () async {
    final places = await source.loadIndex();
    final place = places.firstWhere((place) => place.name == 'Whakatane');
    final table = (await source.loadTable(place))!;
    final times = table.day(DateTime(2027, 11, 28))!;
    final duration = times[DayMoment.isha]!.difference(times[DayMoment.fajr]!);
    expect(duration, greaterThan(Duration.zero));
    expect(duration, lessThan(const Duration(days: 1)));
  });
}
