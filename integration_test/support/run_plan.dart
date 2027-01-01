import 'dart:convert';
import 'dart:io';

typedef PlannedAsset = ({int id, String tag});

/// Bu çalıştırmanın planı: hesaplar, parola ve kullanılacak kayıtlar.
///
/// `tool/integration_test.sh` önce sunucunun durumunu denetler, sonra planı yalnızca `127.0.0.1`'den
/// verir. Parola derlemeye, koda ve çıktıya girmez; yalnızca bellekte durur.
class RunPlan {
  RunPlan._(Map<String, dynamic> json)
    : apiBaseUrl = json['apiBaseUrl'] as String,
      scenario = json['scenario'] as String,
      password = json['password'] as String,
      admin = json['admin'] as String,
      itStaff = json['itStaff'] as String,
      employee = json['employee'] as String,
      asset = (id: json['assetId'] as int, tag: json['assetTag'] as String),
      foreignTicketId = json['foreignTicketId'] as int?;

  static const _url = 'http://127.0.0.1:8765/plan';

  static Future<RunPlan> load() async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10);
    try {
      final response = await (await client.getUrl(Uri.parse(_url))).close();
      if (response.statusCode != 200) {
        throw StateError('Plan alınamadı: ${response.statusCode}');
      }
      final body = await response.transform(utf8.decoder).join();
      return RunPlan._(jsonDecode(body) as Map<String, dynamic>);
    } on SocketException {
      throw StateError(
        'Plan yok: test tool/integration_test.sh ile başlatılır',
      );
    } finally {
      client.close(force: true);
    }
  }

  /// Betiğin denetlediği sunucu; uygulama başka sunucuya bağlıysa senaryo başlamaz.
  final String apiBaseUrl;

  /// `roles`, `readonly` veya `ac15`.
  final String scenario;

  /// Yalnızca okuma: bekçiye hiç yazma izni verilmez, yazan adımlar atlanır.
  bool get isReadOnly => scenario == 'readonly';
  final String password;
  final String admin;
  final String itStaff;
  final String employee;

  /// Betiğin numarasıyla seçtiği cihaz. `roles`: boştaki cihaz. `ac15`: çalışanın kendi zimmetli cihazı.
  final PlannedAsset asset;

  /// [employee]'nin açmadığı bir talep (AC-07).
  final int? foreignTicketId;

  @override
  String toString() => 'RunPlan($scenario, $apiBaseUrl)';
}
