import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../core/app_config.dart';
import '../core/app_exception.dart';
import 'token_storage.dart';

/// Backend ile konuşan tek HTTP istemcisi (docs/03 "API istemcisi").
///
/// - Her isteğe `Authorization: Bearer <token>` ekler (giriş, kayıt ve sağlık kontrolü hariç).
/// - Giriş ve çıkış dışındaki bir istekte 401 gelirse token'ı siler ve [onSessionExpired]'ı çağırır (FR-07).
/// - Backend "önce parolanızı değiştirin" derse [onPasswordChangeRequired]'ı çağırır (FR-04).
/// - Her hatayı [AppException]'a çevirir; çağıran hiçbir zaman DioException görmez.
/// - Log interceptor'ı yoktur: token ve parola log'a yazılmaz.
class ApiClient {
  ApiClient({
    required AppConfig config,
    required TokenStorage tokenStorage,
    this.onSessionExpired,
    this.onPasswordChangeRequired,
    HttpClientAdapter? httpClientAdapter,
  }) : _storage = tokenStorage,
       _dio = Dio(
         BaseOptions(
           baseUrl: '${config.normalizedBaseUrl}/api',
           connectTimeout: connectTimeout,
           receiveTimeout: receiveTimeout,
           contentType: Headers.jsonContentType,
           responseType: ResponseType.json,
         ),
       ) {
    if (httpClientAdapter != null) _dio.httpClientAdapter = httpClientAdapter;
    _dio.interceptors.add(
      InterceptorsWrapper(onRequest: _addToken, onError: _handleAuthErrors),
    );
  }

  static const connectTimeout = Duration(seconds: 10);
  static const receiveTimeout = Duration(seconds: 20);

  /// Token istemeyen uçlar (docs/06 "Oturum gerektirmeyen uçlar").
  static const _publicPaths = {
    '/v1/auth/login',
    '/v1/auth/register',
    '/health',
    '/health/live',
  };

  final Dio _dio;

  final _isConnected = ValueNotifier<bool>(true);

  /// Son istekte sunucudan cevap geldi mi? Hata cevabı da cevaptır. Çevrimdışı liste şeridi bunu
  /// dinler (FR-63); internetin kendisi ayrıca yoklanmaz.
  ValueListenable<bool> get isConnected => _isConnected;
  final TokenStorage _storage;

  /// Oturum düştüğünde çağrılır (AuthProvider bağlanır).
  void Function()? onSessionExpired;

  /// Parola değişimi zorunluyken başka bir uç çağrılırsa çalışır (AuthProvider bağlanır).
  void Function()? onPasswordChangeRequired;

  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? query,
    Duration? receiveTimeout,
  }) => _send('GET', path, query: query, receiveTimeout: receiveTimeout);

  Future<dynamic> post(String path, {Object? data, Duration? receiveTimeout}) =>
      _send('POST', path, data: data, receiveTimeout: receiveTimeout);

  Future<dynamic> put(String path, {Object? data}) =>
      _send('PUT', path, data: data);

  Future<dynamic> patch(String path, {Object? data}) =>
      _send('PATCH', path, data: data);

  Future<dynamic> delete(String path) => _send('DELETE', path);

  Future<dynamic> _send(
    String method,
    String path, {
    Object? data,
    Map<String, dynamic>? query,
    Duration? receiveTimeout,
  }) async {
    try {
      final response = await _dio.request<dynamic>(
        path,
        data: data,
        queryParameters: query,
        options: Options(method: method, receiveTimeout: receiveTimeout),
      );
      _isConnected.value = true;
      return response.data;
    } on DioException catch (e) {
      final error = _toAppException(e);
      if (error.type == AppErrorType.network) {
        _isConnected.value = false;
      } else if (e.response != null) {
        _isConnected.value = true;
      }
      throw error;
    }
  }

  static bool _isPublic(String path) => _publicPaths.contains(path);

  /// 401'i oturum sonu sayılmayan uçlar: hatalı giriş de 401 döner (docs/03 "401 ayrımı"),
  /// çıkışta ise oturum zaten kapanıyordur.
  static bool _ignoresUnauthorized(String path) =>
      path == '/v1/auth/login' || path == '/v1/auth/logout';

  /// Depo okunamıyorsa token yok sayılır; istek askıda kalmaz.
  Future<String?> _readToken() async {
    try {
      final token = await _storage.read();
      return token == null || token.isEmpty ? null : token;
    } on Object {
      return null;
    }
  }

  static String? _authorization(String? token) =>
      token == null ? null : 'Bearer $token';

  Future<void> _addToken(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!_isPublic(options.path)) {
      final value = _authorization(await _readToken());
      if (value != null) options.headers['Authorization'] = value;
    }
    handler.next(options);
  }

  Future<void> _handleAuthErrors(
    DioException e,
    ErrorInterceptorHandler handler,
  ) async {
    final request = e.requestOptions;
    final statusCode = e.response?.statusCode;
    if (statusCode == 401 && !_ignoresUnauthorized(request.path)) {
      // Eski bir istekten geç gelen 401 yeni oturumu kapatmasın: yalnızca isteği gönderen
      // token hâlâ kullanılıyorsa oturum düşer.
      final current = _authorization(await _readToken());
      if (request.headers['Authorization'] == current) {
        try {
          await _storage.delete();
        } on Object {
          // Silinemese de oturum kapatılır; açılışta token yeniden sınanır.
        }
        onSessionExpired?.call();
      }
    } else if (statusCode == 403 &&
        _toAppException(e).type == AppErrorType.mustChangePassword) {
      onPasswordChangeRequired?.call();
    }
    handler.next(e);
  }

  static AppException _toAppException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
      case DioExceptionType.connectionError:
        return const AppException.network();
      case DioExceptionType.badResponse:
        return AppException.fromResponse(
          statusCode: e.response?.statusCode,
          data: e.response?.data,
          path: e.requestOptions.path,
        );
      case DioExceptionType.badCertificate:
      case DioExceptionType.cancel:
      case DioExceptionType.unknown:
        return AppException.server(statusCode: e.response?.statusCode);
    }
  }
}
