import 'package:dio/dio.dart';

import '../core/app_config.dart';
import '../core/app_exception.dart';
import 'token_storage.dart';

/// Backend ile konuşan tek HTTP istemcisi (docs/03 "API istemcisi").
///
/// - Her isteğe `Authorization: Bearer <token>` ekler (giriş, kayıt ve sağlık kontrolü hariç).
/// - Giriş dışındaki bir istekte 401 gelirse token'ı siler ve [onSessionExpired]'ı çağırır (FR-07).
/// - Her hatayı [AppException]'a çevirir; çağıran hiçbir zaman DioException görmez.
/// - Log interceptor'ı yoktur: token ve parola log'a yazılmaz.
class ApiClient {
  ApiClient({
    required AppConfig config,
    required TokenStorage tokenStorage,
    this.onSessionExpired,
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
      InterceptorsWrapper(onRequest: _addToken, onError: _handleUnauthorized),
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
  final TokenStorage _storage;

  /// Oturum düştüğünde çağrılır. AuthProvider Adım 6'da buraya bağlanacak.
  void Function()? onSessionExpired;

  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? query,
    Duration? receiveTimeout,
  }) => _send('GET', path, query: query, receiveTimeout: receiveTimeout);

  Future<dynamic> post(String path, {Object? data}) =>
      _send('POST', path, data: data);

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
      return response.data;
    } on DioException catch (e) {
      throw _toAppException(e);
    }
  }

  static bool _isPublic(String path) => _publicPaths.contains(path);

  static bool _isLogin(String path) => path == '/v1/auth/login';

  Future<void> _addToken(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!_isPublic(options.path)) {
      final token = await _storage.read();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  Future<void> _handleUnauthorized(
    DioException e,
    ErrorInterceptorHandler handler,
  ) async {
    // Hatalı giriş de 401 döner; o bir oturum sonu değildir (docs/03 "401 ayrımı").
    if (e.response?.statusCode == 401 && !_isLogin(e.requestOptions.path)) {
      await _storage.delete();
      onSessionExpired?.call();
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
