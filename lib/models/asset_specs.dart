import '../core/formatters.dart';
import '../core/validators.dart';
import 'enums.dart';

// Kategoriye göre teknik özellik alanları (docs/modules/assets.md "Teknik özellik kuralları").
// Detay ekranı ve form aynı tanımı kullanır.

enum SpecFieldKind { text, integer, decimal, ip, mac, toggle, choice }

class SpecField {
  const SpecField(
    this.key,
    this.label, {
    this.kind = SpecFieldKind.text,
    this.unit,
    this.options = const {},
    this.maxLength,
  });

  /// Backend'deki alan adı.
  final String key;
  final String label;
  final SpecFieldKind kind;
  final String? unit;

  /// Seçim alanında backend değeri → Türkçe ad.
  final Map<String, String> options;

  final int? maxLength;

  bool get isNumber =>
      kind == SpecFieldKind.integer || kind == SpecFieldKind.decimal;

  /// Yazılan metnin backend'e gidecek değeri; boşsa null.
  Object? parse(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;
    return isNumber ? Validators.parseNumber(trimmed) : trimmed;
  }

  /// Alan kuralı; mesajlar backend ile aynıdır.
  String? validate(String? value, {bool required = false}) {
    if (value == null || value.trim().isEmpty) {
      return required ? '$label zorunludur' : null;
    }
    return switch (kind) {
      SpecFieldKind.integer => Validators.positiveInteger(
        value,
        '$label pozitif olmalı',
      ),
      SpecFieldKind.decimal => Validators.decimal(
        value,
        min: 0.1,
        minMessage: '$label pozitif olmalı',
        integerDigits: 3,
        fractionDigits: 1,
        digitsMessage: '$label en fazla 3 basamak ve 1 ondalık',
      ),
      SpecFieldKind.ip => Validators.ipAddress(value),
      SpecFieldKind.mac => Validators.macAddress(value),
      SpecFieldKind.text => Validators.maxLength(
        value,
        maxLength!,
        '$label en fazla $maxLength karakter',
      ),
      SpecFieldKind.toggle || SpecFieldKind.choice => null,
    };
  }

  /// Değerin ekrandaki hali; boşsa null.
  String? display(Object? value) {
    if (value == null || value == '') return null;
    final text = switch (value) {
      true => 'Evet',
      false => 'Hayır',
      num() => formatNumber(value),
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
    SpecField('cpu', 'İşlemci', maxLength: 100),
    SpecField('ramGb', 'RAM', kind: SpecFieldKind.integer, unit: 'GB'),
    SpecField('storageGb', 'Depolama', kind: SpecFieldKind.integer, unit: 'GB'),
    SpecField(
      'storageType',
      'Depolama türü',
      kind: SpecFieldKind.choice,
      options: {'HDD': 'HDD', 'SSD': 'SSD', 'NVME': 'NVMe'},
    ),
    SpecField('osName', 'İşletim sistemi', maxLength: 50),
    SpecField('osVersion', 'Sürüm', maxLength: 50),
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
    SpecField('ipAddress', 'IP adresi', kind: SpecFieldKind.ip),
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
    SpecField('ipAddress', 'IP adresi', kind: SpecFieldKind.ip),
    SpecField('macAddress', 'MAC adresi', kind: SpecFieldKind.mac),
    SpecField('firmwareVersion', 'Firmware', maxLength: 50),
  ],
  SpecType.monitor => const [
    SpecField(
      'screenSizeInch',
      'Ekran boyutu',
      kind: SpecFieldKind.decimal,
      unit: 'inç',
    ),
    SpecField('resolution', 'Çözünürlük', maxLength: 20),
    SpecField(
      'panelType',
      'Panel türü',
      kind: SpecFieldKind.choice,
      options: {'IPS': 'IPS', 'VA': 'VA', 'TN': 'TN', 'OLED': 'OLED'},
    ),
  ],
  SpecType.none => const [],
};
