import 'package:academy_islamic/academy_islamic.dart';
import 'package:flutter_test/flutter_test.dart';

const _kazan = PrayerLocation(55.7961, 49.1064);
const _makkah = PrayerLocation(21.4225, 39.8262);

void main() {
  final date = DateTime(2026, 3, 21);
  const preset = PrayerSettings(
    method: PrayerMethod.northAmerica,
    location: _kazan,
  );

  test('older settings and invalid angles keep the method defaults', () {
    final old = preset.toJson();
    expect(old.containsKey('fajrAngle'), isFalse);
    expect(old.containsKey('ishaAngle'), isFalse);
    expect(PrayerSettings.fromJson(old), preset);
    for (final invalid in [9.9, 22.1, 17.73, double.nan, '15', true]) {
      final restored = PrayerSettings.fromJson({
        ...old,
        'fajrAngle': invalid,
        'ishaAngle': 18.2,
      });
      expect(restored, preset.copyWith(ishaAngle: 18.2));
    }
    expect(
      PrayerSettings.fromJson({'fajrAngle': 10, 'ishaAngle': 22}),
      const PrayerSettings(fajrAngle: 10, ishaAngle: 22),
    );
  });

  test('each city retains its own overrides through save and selection', () {
    final first = preset.copyWith(fajrAngle: 17.7);
    const second = PrayerSettings(location: _makkah, ishaAngle: 18.2);
    final cities = PrayerCities.single(first)
        .add(const PrayerCity(id: 2, settings: second));
    final loaded = PrayerCities.fromJson(cities.toJson());
    expect(loaded.selected.settings, second);
    expect(loaded.select(1).selected.settings, first);
    expect(loaded.select(1).selected.settings.hashCode, first.hashCode);
    expect(first, isNot(preset));
    expect(second, isNot(second.copyWith(clearAngles: true)));
  });

  test('changing the base method or resetting removes stale overrides', () {
    final custom = preset.copyWith(fajrAngle: 12, ishaAngle: 18.2);
    expect(custom.copyWith(method: preset.method), custom);
    expect(custom.adjusted(DayMoment.fajr, 5).ishaAngle, 18.2);
    expect(custom.copyWith(clearAngles: true), preset);
    expect(
      custom.copyWith(clearAngles: true, ishaAngle: 15.5),
      preset.copyWith(ishaAngle: 15.5),
    );
    expect(
      custom.copyWith(method: PrayerMethod.russia),
      preset.copyWith(method: PrayerMethod.russia),
    );
  });

  test('ISNA 12/15 changes only Fajr and preserves the existing shifts', () {
    final base = preset
        .adjusted(DayMoment.fajr, 2)
        .copyWith(asr: AsrSchool.hanafi);
    final custom = base.copyWith(fajrAngle: 12);
    final before = dayTimes(base, _kazan, date);
    final after = dayTimes(custom, _kazan, date);
    expect(after, {
      ...before,
      DayMoment.fajr: before[DayMoment.fajr]!.add(const Duration(minutes: 20)),
    });
    expect(daysTimes(custom, _kazan, date, 2).first, after);
    expect(
      nightTimes(custom, _kazan, date),
      isNot(nightTimes(base, _kazan, date)),
    );
  });

  test('Isha switches from fixed interval to angle and back under Auto', () {
    const base = PrayerSettings(location: _makkah);
    final before = dayTimes(base, _makkah, date);
    final custom = base.copyWith(ishaAngle: 12);
    final after = dayTimes(custom, _makkah, date);
    expect(
      before[DayMoment.isha]!.difference(before[DayMoment.maghrib]!),
      const Duration(minutes: 90),
    );
    expect(after[DayMoment.isha]!.isBefore(before[DayMoment.isha]!), isTrue);
    expect(after, {...before, DayMoment.isha: after[DayMoment.isha]!});
    expect(dayTimes(custom.copyWith(clearAngles: true), _makkah, date), before);
  });

  test('committee retains its seventh of the night from 55° north', () {
    for (final location in [const PrayerLocation(55, 49), _kazan]) {
      final base = preset.copyWith(
        location: location,
        method: PrayerMethod.moonsighting,
        highLatitude: PrayerHighLatitude.middleOfTheNight,
      );
      final custom = base.copyWith(fajrAngle: 12, ishaAngle: 12);
      expect(dayTimes(custom, location, date), dayTimes(base, location, date));
      expect(
        nightTimes(custom, location, date),
        nightTimes(base, location, date),
      );
    }
  });

  test(
    'a single override leaves the other five moments intact for all methods',
    () {
      for (final method in PrayerMethod.values) {
        final location = method == PrayerMethod.moonsighting ? _makkah : _kazan;
        final base = preset.copyWith(method: method, location: location);
        final before = dayTimes(base, location, date);
        for (final moment in [DayMoment.fajr, DayMoment.isha]) {
          final custom = moment == DayMoment.fajr
              ? base.copyWith(fajrAngle: 10.5)
              : base.copyWith(ishaAngle: 10.5);
          final after = dayTimes(custom, location, date);
          expect(
            after[moment],
            isNot(before[moment]),
            reason: '$method $moment',
          );
          expect(after, {
            ...before,
            moment: after[moment]!,
          }, reason: '$method $moment');
        }
      }
    },
  );

  test('a published table ignores custom angles but keeps shifts', () {
    final place = PrayerTablePlace(
      id: 'a',
      name: 'A',
      kind: PrayerTableKind.official,
      source: 'Test',
      location: _kazan,
      file: 'a.json',
      revision: '1',
      start: DateTime.utc(2026, 3, 21),
      days: 1,
    );
    final table = PrayerTable(place, const [120, 240, 780, 1020, 1230, 1350]);
    final settings = preset
        .copyWith(
          fajrAngle: 12,
          ishaAngle: 18.2,
          tableId: place.id,
          table: table,
        )
        .adjusted(DayMoment.isha, -3);
    expect(dayTimes(settings, _kazan, date), {
      ...table.day(date)!,
      DayMoment.isha: DateTime(2026, 3, 21, 22, 27),
    });
    expect(settings.copyWith(clearTable: true).ishaAngle, 18.2);
  });
}
