import 'package:flutter_test/flutter_test.dart';
import 'package:itops_mobile/core/app_exception.dart';

/// docs/03 "Hataların ele alınması" tablosu. Gövdeler backend'in ErrorResponse biçimindedir.
Map<String, Object?> _body(int status, String message, {Map? fieldErrors}) => {
  'timestamp': '2026-12-22T10:00:00Z',
  'status': status,
  'error': 'x',
  'message': message,
  'path': '/api/v1/x',
  'fieldErrors': fieldErrors,
};

AppException _map(int? status, Object? data, {String path = '/v1/assets'}) =>
    AppException.fromResponse(statusCode: status, data: data, path: path);

void main() {
  test('400: validation, backend mesajı ve alan hataları', () {
    final e = _map(
      400,
      _body(
        400,
        'Doğrulama hatası',
        fieldErrors: {'email': 'Geçersiz e-posta'},
      ),
    );
    expect(e.type, AppErrorType.validation);
    expect(e.message, 'Doğrulama hatası');
    expect(e.fieldErrors, {'email': 'Geçersiz e-posta'});
  });

  test(
    '401 giriş isteğinde: unauthorized, backend mesajı (oturum sonu değil)',
    () {
      const msg = 'E-posta veya parola hatalı ya da hesap kullanıma açık değil';
      final e = _map(401, _body(401, msg), path: '/v1/auth/login');
      expect(e.type, AppErrorType.unauthorized);
      expect(e.message, msg);
    },
  );

  test('401 diğer isteklerde: sessionExpired, sabit mesaj', () {
    final e = _map(401, _body(401, 'Kimlik doğrulaması gerekli'));
    expect(e.type, AppErrorType.sessionExpired);
    expect(e.message, AppErrorMessages.sessionExpired);
  });

  test('403 parola değişimi zorunlu: mustChangePassword', () {
    final e = _map(
      403,
      _body(403, 'Devam etmeden önce parolanızı değiştirmelisiniz'),
    );
    expect(e.type, AppErrorType.mustChangePassword);
  });

  test('403 diğer: forbidden, sabit mesaj', () {
    final e = _map(403, _body(403, 'Bu işlem için yetkiniz yok'));
    expect(e.type, AppErrorType.forbidden);
    expect(e.message, AppErrorMessages.forbidden);
  });

  test('404: notFound, sabit mesaj', () {
    final e = _map(404, _body(404, 'Asset 5 bulunamadı'));
    expect(e.type, AppErrorType.notFound);
    expect(e.message, AppErrorMessages.notFound);
  });

  test('409: conflict, backend mesajı', () {
    final e = _map(409, _body(409, 'Cihaz zaten zimmetli'));
    expect(e.type, AppErrorType.conflict);
    expect(e.message, 'Cihaz zaten zimmetli');
  });

  test('5xx ve bilinmeyen kodlar: server, teknik ayrıntı yok', () {
    for (final status in [500, 502, 503, 418, null]) {
      final e = _map(status, _body(500, 'NullPointerException at ...'));
      expect(e.type, AppErrorType.server, reason: '$status');
      expect(e.message, AppErrorMessages.server);
    }
  });

  test('gövde okunamazsa yedek Türkçe mesaj kullanılır', () {
    expect(_map(400, '<html>').message, AppErrorMessages.validation);
    expect(_map(409, null).message, AppErrorMessages.conflict);
    expect(
      _map(401, null, path: '/v1/auth/login').message,
      AppErrorMessages.unauthorized,
    );
  });

  test('network hatası sabit mesaj taşır', () {
    const e = AppException.network();
    expect(e.type, AppErrorType.network);
    expect(e.message, AppErrorMessages.network);
  });
}
