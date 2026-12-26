import 'dart:typed_data';

/// TrueType `cmap` tablosundaki (biçim 4 ve 12) karakterler.
Set<int> readCodePoints(ByteData data) {
  final result = <int>{};
  for (var i = 0; i < data.getUint16(4); i++) {
    final record = 12 + 16 * i;
    if (data.getUint32(record) != 0x636D6170) continue; // 'cmap'
    final cmap = data.getUint32(record + 8);
    for (var j = 0; j < data.getUint16(cmap + 2); j++) {
      final table = cmap + data.getUint32(cmap + 8 + 8 * j);
      switch (data.getUint16(table)) {
        case 4:
          final segments = data.getUint16(table + 6) ~/ 2;
          for (var s = 0; s < segments; s++) {
            final end = data.getUint16(table + 14 + 2 * s);
            final start = data.getUint16(table + 16 + 2 * (segments + s));
            for (var c = start; c <= end && c != 0xFFFF; c++) {
              result.add(c);
            }
          }
        case 12:
          for (var g = 0; g < data.getUint32(table + 12); g++) {
            final group = table + 16 + 12 * g;
            final end = data.getUint32(group + 4);
            for (var c = data.getUint32(group); c <= end; c++) {
              result.add(c);
            }
          }
      }
    }
  }
  return result;
}
