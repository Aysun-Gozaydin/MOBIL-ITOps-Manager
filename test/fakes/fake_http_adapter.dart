import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Gerçek ağa çıkmadan Dio'ya cevap veren sahte bağlantı katmanı.
/// Gönderilen istekler [requests] listesinde saklanır; cevabı [handler] üretir.
class FakeHttpAdapter implements HttpClientAdapter {
  FakeHttpAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

/// JSON gövdeli sahte cevap.
ResponseBody jsonResponse(Object? body, int statusCode) =>
    ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
