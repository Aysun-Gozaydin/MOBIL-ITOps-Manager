import '../core/app_exception.dart';

// Repository'lerin ortak JSON okuması. Beklenmeyen biçimde teknik ayrıntı gösterilmez,
// `server` hatası verilir (NFR-04).

T parseObject<T>(Object? data, T Function(Map<String, dynamic>) fromJson) {
  if (data is! Map<String, dynamic>) throw const AppException.server();
  try {
    return fromJson(data);
  } on Object {
    throw const AppException.server();
  }
}

List<T> parseList<T>(Object? data, T Function(Map<String, dynamic>) fromJson) {
  if (data is! List) throw const AppException.server();
  return [for (final item in data) parseObject(item, fromJson)];
}
