import 'dart:typed_data';

/// Inverse of tool/pack_prayer_tables.py. Six absolute minutes on day one,
/// then three bits per change (-3…+3). Code 7 precedes an absolute minute.
/// Fields are stored least significant bit first, with zero padding at EOF.
Uint16List unpackPrayerMinutes(ByteData data, int days) {
  const perDay = 6;
  final minutes = Uint16List(days * perDay);
  var offset = 0;
  var buffer = 0;
  var bits = 0;

  int read(int width) {
    while (bits < width) {
      if (offset >= data.lengthInBytes) {
        throw const FormatException('Truncated prayer table');
      }
      buffer |= data.getUint8(offset++) << bits;
      bits += 8;
    }
    final value = buffer & ((1 << width) - 1);
    buffer >>= width;
    bits -= width;
    return value;
  }

  for (var i = 0; i < minutes.length; i++) {
    final code = i < perDay ? 7 : read(3);
    final minute = code == 7 ? read(16) : minutes[i - perDay] + code - 3;
    if (minute < 0 || minute >= 1440) {
      throw FormatException('Invalid minute at position $i');
    }
    minutes[i] = minute;
  }
  if (offset != data.lengthInBytes || buffer != 0) {
    throw const FormatException('Trailing data in prayer table');
  }
  return minutes;
}
