import 'enums.dart';

// Kategoriye göre teknik özellik alanları (docs/modules/assets.md "Teknik özellik kuralları").
// Detay ekranı ve form aynı tanımı kullanır.

enum SpecFieldKind { text, integer, decimal, toggle, choice }

class SpecField {
  const SpecField(
    this.key,
    this.label, {
    this.kind = SpecFieldKind.text,
    this.unit,
    this.options = const {},
  });

  /// Backend'deki alan adı.
  final String key;
  final String label;
  final SpecFieldKind kind;
  final String? unit;

  /// Seçim alanında backend değeri → Türkçe ad.
  final Map<String, String> options;

  /// Değerin ekrandaki hali; boşsa null.
  String? display(Object? value) {
    if (value == null || value == '') return null;
    final text = switch (value) {
      true => 'Evet',
      false => 'Hayır',
      num() => '$value'.replaceAll('.', ','),
      _ => options[value] ?? '$value',
    };
    return unit == null ? text : '$text $unit';
  }
}

/// Türün alanları; ilki zorunludur.
List<SpecField> specFieldsOf(SpecType type) => switch (type) {
  SpecType.computer => const [
    SpecField(
      'computerKind',
      'Bilgisayar türü',
      kind: SpecFieldKind.choice,
      options: {'LAPTOP': 'Dizüstü', 'DESKTOP': 'Masaüstü', 'SERVER': 'Sunucu'},
    ),
    SpecField('cpu', 'İşlemci'),
    SpecField('ramGb', 'RAM', kind: SpecFieldKind.integer, unit: 'GB'),
    SpecField('storageGb', 'Depolama', kind: SpecFieldKind.integer, unit: 'GB'),
    SpecField(
      'storageType',
      'Depolama türü',
      kind: SpecFieldKind.choice,
      options: {'HDD': 'HDD', 'SSD': 'SSD', 'NVME': 'NVMe'},
    ),
    SpecField('osName', 'İşletim sistemi'),
    SpecField('osVersion', 'Sürüm'),
  ],
  SpecType.printer => const [
    SpecField(
      'printerType',
      'Yazıcı türü',
      kind: SpecFieldKind.choice,
      options: {
        'LASER': 'Lazer',
        'INKJET': 'Mürekkep püskürtmeli',
        'DOT_MATRIX': 'Nokta vuruşlu',
        'MULTIFUNCTION': 'Çok işlevli',
      },
    ),
    SpecField('color', 'Renkli', kind: SpecFieldKind.toggle),
    SpecField('duplex', 'Çift taraflı', kind: SpecFieldKind.toggle),
    SpecField('ipAddress', 'IP adresi'),
  ],
  SpecType.network => const [
    SpecField(
      'deviceType',
      'Ağ cihazı türü',
      kind: SpecFieldKind.choice,
      options: {
        'SWITCH': 'Anahtar',
        'ROUTER': 'Yönlendirici',
        'ACCESS_POINT': 'Erişim noktası',
        'FIREWALL': 'Güvenlik duvarı',
      },
    ),
    SpecField('portCount', 'Port sayısı', kind: SpecFieldKind.integer),
    SpecField('ipAddress', 'IP adresi'),
    SpecField('macAddress', 'MAC adresi'),
    SpecField('firmwareVersion', 'Firmware'),
  ],
  SpecType.monitor => const [
    SpecField(
      'screenSizeInch',
      'Ekran boyutu',
      kind: SpecFieldKind.decimal,
      unit: 'inç',
    ),
    SpecField('resolution', 'Çözünürlük'),
    SpecField(
      'panelType',
      'Panel türü',
      kind: SpecFieldKind.choice,
      options: {'IPS': 'IPS', 'VA': 'VA', 'TN': 'TN', 'OLED': 'OLED'},
    ),
  ],
  SpecType.none => const [],
};
