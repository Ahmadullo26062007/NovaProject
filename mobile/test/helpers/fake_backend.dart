import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

typedef Handler = (int, Map<String, Object?>) Function(RequestOptions o);

Map<String, Object?> ok(Object? data, [Map<String, Object?> meta = const {}]) => {'success': true, 'data': data, 'meta': meta};

Map<String, Object?> apiError(String code, {Map<String, Object?> details = const {}, Map<String, Object?>? fields}) => {
  'success': false,
  'error': {'code': code, 'message': code, 'details': details, 'fields': ?fields},
};

/// Routes "METHOD /path" to canned responses and records every request.
class FakeBackend implements HttpClientAdapter {
  FakeBackend(this.handlers, {this.fallbackGet});

  final Map<String, Handler> handlers;

  /// Answer for unrouted GETs (unrouted writes get 404).
  final Map<String, Object?> Function(String path)? fallbackGet;
  final requests = <RequestOptions>[];

  /// While true every request fails like a dropped connection (the request is still recorded).
  bool offline = false;

  List<RequestOptions> called(String key) => requests.where((r) => '${r.method} ${r.path}' == key).toList();

  Map<String, Object?> body(String key, [int index = -1]) {
    final list = called(key);
    return (list[index < 0 ? list.length + index : index].data as Map).cast<String, Object?>();
  }

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(o);
    if (offline) throw DioException(requestOptions: o, type: DioExceptionType.connectionError);
    final handler = handlers['${o.method} ${o.path}'];
    final (status, json) = handler != null
        ? handler(o)
        : (o.method == 'GET' && fallbackGet != null ? (200, fallbackGet!(o.path)) : (404, apiError('NOT_FOUND')));
    return ResponseBody.fromString(
      jsonEncode(json),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
