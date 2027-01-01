import 'write_guard.dart';

/// AC-15 senaryosunun metinleri. Başlık ve açıklama `tool/integration_run.py` ile aynıdır.
abstract final class ScenarioTexts {
  static const title = 'Bilgisayar açılmıyor';
  static const description = 'Güç tuşuna basınca tepki vermiyor.';
  static const maintenance = 'Güç kablosu kontrolü';
  static const resolution = 'Güç kablosu yenilendi.';
  static const closing = 'Cihaz çalışıyor, talep kapatıldı.';
}

// İzin listesi (docs/prompts/testing/testing.md "Buluta yazma güvenliği"): izin kayıt numarasına ve birebir
// gövdeye verilir. Kaydın adı izin için yeterli değildir, çünkü aynı adda başka kayıt olabilir.

/// `roles`: yalnızca bu cihaz "Arızalı" ve yeniden "Müsait" olur.
List<WriteRule> assetStatusRules(int assetId) => [
  for (final status in ['FAULTY', 'AVAILABLE'])
    _status('/v1/assets/$assetId/status', status),
];

/// `ac15`: bu cihaza tek talep.
List<WriteRule> ticketCreateRules(int assetId) => [
  WriteRule(
    'POST',
    '/v1/tickets',
    max: 1,
    allows: (body) =>
        body['title'] == ScenarioTexts.title &&
        body['description'] == ScenarioTexts.description &&
        body['assetId'] == assetId &&
        body['priority'] == null,
  ),
];

/// `ac15`: numarası sunucudan dönen talebin önceliği, üç durumu ve ona bağlı tek bakım.
List<WriteRule> ticketFlowRules(int ticketId, int assetId) => [
  WriteRule(
    'PATCH',
    '/v1/tickets/$ticketId',
    max: 1,
    allows: (body) => body['priority'] == 'HIGH' && body.length == 1,
  ),
  _status('/v1/tickets/$ticketId/status', 'IN_PROGRESS'),
  _status(
    '/v1/tickets/$ticketId/status',
    'RESOLVED',
    note: ScenarioTexts.resolution,
  ),
  _status(
    '/v1/tickets/$ticketId/status',
    'CLOSED',
    note: ScenarioTexts.closing,
  ),
  WriteRule(
    'POST',
    '/v1/maintenance',
    max: 1,
    allows: (body) =>
        body['assetId'] == assetId &&
        body['ticketId'] == ticketId &&
        body['description'] == ScenarioTexts.maintenance,
  ),
];

/// `ac15`: numarası sunucudan dönen bakım başlar ve tamamlanır.
List<WriteRule> maintenanceStatusRules(int maintenanceId) => [
  for (final status in ['IN_PROGRESS', 'COMPLETED'])
    _status('/v1/maintenance/$maintenanceId/status', status),
];

WriteRule _status(String path, String status, {String? note}) => WriteRule(
  'PATCH',
  path,
  max: 1,
  allows: (body) => body['status'] == status && body['note'] == note,
);
