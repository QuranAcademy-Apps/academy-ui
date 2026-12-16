import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'packed_prayer_table.dart';
import 'prayer_calculator.dart';
import 'prayer_settings.dart';
import 'prayer_table.dart';

/// Where the published tables come from. The app ships an asset source; a
/// remote one (a backend serving the same index and per-place files) plugs in
/// here without touching the repository or the screens.
abstract interface class PrayerTableSource {
  /// Every place with a table.
  Future<List<PrayerTablePlace>> loadIndex();

  /// The table of [place], or null when the source has none.
  Future<PrayerTable?> loadTable(PrayerTablePlace place);
}

/// Tables bundled with the app: `<root>/index.json` and one file per place.
class AssetPrayerTableSource implements PrayerTableSource {
  AssetPrayerTableSource(
    this._bundle, {
    this.root = 'packages/academy_islamic/assets/prayer_tables',
  });

  final AssetBundle _bundle;
  final String root;

  @override
  Future<List<PrayerTablePlace>> loadIndex() async {
    final indices = await Future.wait([
      _readIndex('index.json'),
      for (final name in [
        'kazakhstan',
        'uae',
        'asia-official',
        'kyrgyzstan',
        'west-local',
      ])
        _readOptionalIndex('$name.json'),
      _readOptionalIndex('calculated.json'),
      _readWorldIndex(),
    ]);
    final published = indices
        .take(indices.length - 2)
        .expand((places) => places);
    final byCountry = <String, List<PrayerTablePlace>>{};
    for (final place in published) {
      byCountry.putIfAbsent(place.country, () => []).add(place);
    }
    bool duplicatesPublished(
      PrayerTablePlace place, {
      bool fullCoverage = false,
    }) {
      return byCountry[place.country]?.any((official) {
            if (official.kind != PrayerTableKind.official) return false;
            if (fullCoverage &&
                (official.start.isAfter(place.start) ||
                    official.start
                        .add(Duration(days: official.days))
                        .isBefore(
                          place.start.add(Duration(days: place.days)),
                        ))) {
              return false;
            }
            return official.location.distanceKmTo(place.location) < 4 ||
                (official.name == place.name &&
                    official.region == place.region);
          }) ??
          false;
    }

    return [
      ...published,
      for (final place in indices[indices.length - 2])
        if (place.country == 'Россия' || !duplicatesPublished(place)) place,
      for (final place in indices.last)
        if (!duplicatesPublished(place, fullCoverage: true)) place,
    ];
  }

  Future<List<PrayerTablePlace>> _readWorldIndex() async {
    try {
      return await compute(
        _decodeWorldIndex,
        await _bundle.loadString('$root/world-calculated.json'),
      );
    } on FlutterError {
      return const [];
    }
  }

  Future<List<PrayerTablePlace>> _readOptionalIndex(String file) async {
    try {
      return await _readIndex(file);
    } on FlutterError {
      return const [];
    }
  }

  Future<List<PrayerTablePlace>> _readIndex(String file) async {
    final index = jsonDecode(
      await _bundle.loadString('$root/$file'),
    ) as Map<String, dynamic>;
    return [
      for (final place in index['places'] as List)
        PrayerTablePlace.fromJson(place as Map<String, dynamic>),
    ];
  }

  @override
  Future<PrayerTable?> loadTable(PrayerTablePlace place) async {
    if (place.calculation case final calculation?) {
      final settings = PrayerSettings(
        method: calculation.method,
        asr: calculation.asr,
      );
      final location = place.location;
      return PrayerTable.calculated(place, (date) {
        DayTimes at(PrayerLocation where, DateTime day) {
          final times = dayTimes(settings, where, day);
          final utcNoon = times[DayMoment.dhuhr]!.toUtc();
          final noon = utcNoon.add(calculation.offsetAt(utcNoon));
          // Near the date line, the UTC solar transit can map to the next
          // civil day. Keep the requested day in the city's clock.
          final shift = DateTime.utc(
            day.year,
            day.month,
            day.day,
          ).difference(DateTime.utc(noon.year, noon.month, noon.day));
          return times.map((moment, time) {
            final utc = time.toUtc().add(shift);
            final wall = utc.add(calculation.offsetAt(utc));
            return MapEntry(
              moment,
              DateTime(wall.year, wall.month, wall.day, wall.hour, wall.minute),
            );
          });
        }

        final times = at(location, date);
        if (_isOrderedDay(times)) return times;
        // On polar days the nearest-day algorithm can return events out of
        // order. Use the same longitude at a latitude with sunrise and sunset.
        final latitude = location.latitude.clamp(-65.0, 65.0).toDouble();
        final where = PrayerLocation(latitude, location.longitude);
        final resolved = latitude == location.latitude
            ? times
            : at(where, date);
        if (_isOrderedDay(resolved)) return resolved;
        // A missing twilight angle can wrap across the meridian. Use one
        // seventh of the night when the usual estimate cannot fit the day.
        final sunrise = resolved[DayMoment.sunrise]!;
        final sunset = resolved[DayMoment.maghrib]!;
        final fajr = resolved[DayMoment.fajr]!;
        final isha = resolved[DayMoment.isha]!;
        // A half-night estimate can make consecutive days touch; shorten the
        // estimated twilight in that case as well.
        final overlap = isha.difference(fajr) >= const Duration(days: 1);
        if (overlap ||
            !fajr.isBefore(sunrise) ||
            sunrise.difference(fajr) >= const Duration(hours: 12)) {
          final yesterday = DateTime(date.year, date.month, date.day - 1);
          final previousSunset = at(where, yesterday)[DayMoment.maghrib]!;
          resolved[DayMoment.fajr] = sunrise.subtract(
            Duration(
              minutes: sunrise.difference(previousSunset).inMinutes ~/ 7,
            ),
          );
        }
        if (overlap ||
            !isha.isAfter(sunset) ||
            isha.difference(sunset) >= const Duration(hours: 12)) {
          final tomorrow = DateTime(date.year, date.month, date.day + 1);
          final nextSunrise = at(where, tomorrow)[DayMoment.sunrise]!;
          resolved[DayMoment.isha] = sunset.add(
            Duration(minutes: nextSunrise.difference(sunset).inMinutes ~/ 7),
          );
        }
        return resolved;
      });
    }
    try {
      // The index keeps the original JSON paths for the source tools.
      final file = place.file.split('/').last.replaceFirst('.json', '.bin');
      final data = await _bundle.load('$root/packed/$file');
      return PrayerTable(place, unpackPrayerMinutes(data, place.days));
    } on FlutterError {
      return null; // the file is not in the bundle
    }
  }
}

List<PrayerTablePlace> _decodeWorldIndex(String source) {
  final index = jsonDecode(source) as Map<String, dynamic>;
  final start = DateTime.parse('${index['start']}T00:00:00Z');
  final days = index['days'] as int;
  final revision = index['revision'] as String;
  final zones = [
    for (final zone in index['zones'] as List)
      [for (final [int from, int offset] in zone as List) (from, offset)],
  ];
  return [
    for (final [
          String country,
          String method,
          String label,
          bool hanafi,
          List cities,
        ]
        in index['countries'] as List)
      for (final [
            int id,
            String name,
            String region,
            num lat,
            num lon,
            int zone,
          ]
          in cities)
        PrayerTablePlace(
          id: 'geonames-$id',
          name: name,
          country: country,
          region: region,
          kind: PrayerTableKind.calculated,
          source: 'Расчётное расписание ($label)',
          file: '',
          revision: revision,
          location: PrayerLocation(lat.toDouble(), lon.toDouble()),
          start: start,
          days: days,
          calculation: PrayerTableCalculation(
            method: PrayerMethod.values.byName(method),
            asr: hanafi ? AsrSchool.hanafi : AsrSchool.standard,
            utcOffsetMinutes: zones[zone].first.$2,
            transitions: zones[zone],
          ),
        ),
  ];
}

bool _isOrderedDay(DayTimes times) {
  DateTime? previous;
  for (final time in times.values) {
    if (previous != null && time.isBefore(previous)) return false;
    previous = time;
  }
  return times[DayMoment.isha]!.difference(times[DayMoment.fajr]!) <
      const Duration(days: 1);
}
