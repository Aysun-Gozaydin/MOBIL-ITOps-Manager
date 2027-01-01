import 'dart:typed_data';

import 'package:dio/dio.dart';

/// İzin verilen bir yazma isteği. [max] kez gönderilebilir, gövdesi [allows]'a uymalıdır.
class WriteRule {
  WriteRule(this.method, String path, {required this.max, this.allows})
    : _path = RegExp('^$path\$');

  final String method;

  /// `/api` sonrası yol, düzenli ifade olarak.
  final RegExp _path;
  final int max;
  final bool Function(Map<String, dynamic> body)? allows;
  int used = 0;

  bool matches(String method, String path, Map<String, dynamic> body) =>
      this.method == method &&
      _path.hasMatch(path) &&
      (allows?.call(body) ?? true);
}

/// Uygulama ile ağ arasındaki bekçi (`docs/prompts/testing/testing.md` "Buluta yazma güvenliği").
///
/// Okumalar serbesttir. Yazma isteği yalnızca bir [WriteRule]'a uyuyorsa ve sınırı dolmadıysa gider;
/// değilse **ağa hiç çıkmadan** hata olur ve [violation] dolar. Cevabı gelmeyen istek de sayılır,
/// çünkü sunucu kaydetmiş olabilir.
class WriteGuard implements HttpClientAdapter {
  WriteGuard(this._inner, [List<WriteRule> rules = const []])
    : _rules = [...rules];

  final HttpClientAdapter _inner;
  final List<WriteRule> _rules;
  ({String method, String path})? _probe;

  /// İlk ihlal; doluysa senaryo durur.
  String? get violation => _violation;
  String? _violation;

  void allow(WriteRule rule) => _rules.add(rule);

  /// Reddedilmesi beklenen istek için tek geçişlik izin (R15). Gövde boş olmalıdır: yetki bozuk
  /// olsaydı bile sunucu doğrulamada durur, kayıt oluşmazdı. 403 dışındaki cevap ihlaldir.
  void expectForbidden(String method, String path) =>
      _probe = (method: method, path: path);

  Never _refuse(String reason) {
    _violation ??= reason;
    throw StateError(reason);
  }

  static Map<String, dynamic> _bodyOf(Object? data) =>
      data is Map<String, dynamic> ? data : const {};

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final method = options.method.toUpperCase();
    final path = options.path;
    final request = '$method $path';
    if (_violation != null) _refuse('Önceki ihlalden sonra istek: $request');

    final probe = _probe;
    if (probe != null && probe.method == method && probe.path == path) {
      _probe = null;
      if (_bodyOf(options.data).isNotEmpty) {
        _refuse('Red denemesinin gövdesi boş değil: $request');
      }
      final response = await _inner.fetch(options, requestStream, cancelFuture);
      if (response.statusCode != 403) {
        _refuse('403 bekleniyordu, ${response.statusCode} geldi: $request');
      }
      return response;
    }

    if (method != 'GET') {
      final body = _bodyOf(options.data);
      final matching = _rules.where((r) => r.matches(method, path, body));
      if (matching.isEmpty) _refuse('İzin verilmeyen yazma: $request');
      final rule = matching.firstWhere(
        (r) => r.used < r.max,
        orElse: () => _refuse('Yazma sınırı doldu: $request'),
      );
      rule.used++;
    }
    return _inner.fetch(options, requestStream, cancelFuture);
  }

  @override
  void close({bool force = false}) => _inner.close(force: force);
}
