import 'dart:async';

import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';

import 'api_exception.dart';

/// Unwrapped success envelope: `{success: true, data, meta}`.
class ApiResult {
  const ApiResult(this.data, this.meta);

  final Object? data;
  final Map<String, Object?> meta;

  Map<String, Object?> get map => (data as Map).cast<String, Object?>();

  List<Map<String, Object?>> get list => (data as List).map((e) => (e as Map).cast<String, Object?>()).toList();
}

typedef TokenReader = FutureOr<String?> Function();
typedef LocaleReader = String Function();

/// Thin wrapper around Dio for the NOVA API (`/api/v1`):
///  - bearer token, Accept-Language and Idempotency-Key on every mutating call;
///  - safe retries on connection failures (mutations reuse their Idempotency-Key, so the
///    server never applies them twice — e.g. a transaction is not booked twice);
///  - error envelope → [ApiException].
class ApiClient {
  ApiClient({
    required String baseUrl,
    required TokenReader token,
    required LocaleReader locale,
    void Function()? onUnauthorized,
    HttpClientAdapter? adapter,
    List<Duration> retryDelays = const [Duration(milliseconds: 400), Duration(milliseconds: 1200)],
  }) : _dio = Dio(
         BaseOptions(
           baseUrl: baseUrl,
           connectTimeout: const Duration(seconds: 10),
           receiveTimeout: const Duration(seconds: 20),
           headers: {'Accept': 'application/json'},
           contentType: Headers.jsonContentType,
           responseType: ResponseType.json,
         ),
       ) {
    if (adapter != null) _dio.httpClientAdapter = adapter;
    _dio.interceptors.addAll([
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final value = await token();
          if (value != null && value.isNotEmpty) options.headers['Authorization'] = 'Bearer $value';
          options.headers['Accept-Language'] = locale();
          if (options.method != 'GET' && options.method != 'HEAD') {
            options.headers.putIfAbsent('Idempotency-Key', () => _uuid.v7());
          }
          handler.next(options);
        },
        onError: (error, handler) {
          // Only a rejected token ends the session — not e.g. INVALID_CREDENTIALS (also 401)
          // from a wrong password on login or password change.
          final body = error.response?.data;
          final code = body is Map && body['error'] is Map ? (body['error'] as Map)['code'] : null;
          if (error.response?.statusCode == 401 && code == 'UNAUTHENTICATED' && onUnauthorized != null) onUnauthorized();
          handler.next(error);
        },
      ),
      _RetryInterceptor(_dio, retryDelays),
    ]);
  }

  final Dio _dio;
  static const _uuid = Uuid();

  Dio get dio => _dio;

  Future<ApiResult> get(String path, {Map<String, Object?>? query}) => _send(() => _dio.get<Object?>(path, queryParameters: query));

  /// [receiveTimeout] overrides the default 20 s for slow calls (an AI turn can take minutes).
  Future<ApiResult> post(String path, {Object? body, Duration? receiveTimeout}) => _send(
    () => _dio.post<Object?>(
      path,
      data: body,
      options: receiveTimeout == null ? null : Options(receiveTimeout: receiveTimeout),
    ),
  );

  Future<ApiResult> patch(String path, {Object? body}) => _send(() => _dio.patch<Object?>(path, data: body));

  Future<ApiResult> put(String path, {Object? body}) => _send(() => _dio.put<Object?>(path, data: body));

  Future<ApiResult> delete(String path, {Map<String, Object?>? query, Object? body}) =>
      _send(() => _dio.delete<Object?>(path, queryParameters: query, data: body));

  Future<ApiResult> _send(Future<Response<Object?>> Function() request) async {
    try {
      final response = await request();
      final body = response.data;
      if (body is Map && body['success'] == true) {
        return ApiResult(body['data'], (body['meta'] as Map?)?.cast<String, Object?>() ?? const {});
      }
      throw ApiException(kind: ApiErrorKind.unknown, statusCode: response.statusCode);
    } on DioException catch (e) {
      throw mapError(e);
    }
  }

  static ApiException mapError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionError:
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const ApiException(kind: ApiErrorKind.network);
      default:
        break;
    }

    final status = e.response?.statusCode;
    final body = e.response?.data;
    if (body is Map && body['error'] is Map) {
      final error = (body['error'] as Map).cast<String, Object?>();
      final code = error['code'] as String?;
      final fields = <String, List<String>>{};
      final rawFields = error['fields'];
      if (rawFields is Map) {
        rawFields.forEach((key, value) {
          fields['$key'] = value is List ? value.map((v) => '$v').toList() : ['$value'];
        });
      }
      return ApiException(
        kind: ApiException.kindFor(status, code),
        code: code,
        message: error['message'] as String?,
        statusCode: status,
        fields: fields,
        details: (error['details'] as Map?)?.cast<String, Object?>() ?? const {},
      );
    }

    return ApiException(kind: ApiException.kindFor(status, null), statusCode: status);
  }
}

/// Retries requests that never reached the server (connection errors / timeouts).
/// Safe for mutations because they carry an Idempotency-Key that is reused on retry.
class _RetryInterceptor extends Interceptor {
  _RetryInterceptor(this._dio, this._delays);

  final Dio _dio;
  final List<Duration> _delays;

  static const _attemptKey = 'nova_retry_attempt';

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final retryable = err.type == DioExceptionType.connectionError || err.type == DioExceptionType.connectionTimeout;
    final attempt = (err.requestOptions.extra[_attemptKey] as int?) ?? 0;

    if (!retryable || attempt >= _delays.length) {
      return handler.next(err);
    }

    await Future<void>.delayed(_delays[attempt]);
    final options = err.requestOptions..extra[_attemptKey] = attempt + 1;
    try {
      handler.resolve(await _dio.fetch<Object?>(options));
    } on DioException catch (e) {
      handler.next(e);
    }
  }
}
