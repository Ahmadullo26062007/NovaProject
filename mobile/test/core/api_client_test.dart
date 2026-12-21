import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nova/core/network/api_client.dart';
import 'package:nova/core/network/api_exception.dart';

/// Scripted transport: each call pops the next response (or throws a connection error).
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.script);

  final List<Object> script;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    final next = script.removeAt(0);
    if (next is DioExceptionType) throw DioException(requestOptions: options, type: next);
    final (status, body) = next as (int, Object);
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  ApiClient client(FakeAdapter adapter, {String? token = 'tok', void Function()? onUnauthorized}) => ApiClient(
    baseUrl: 'http://api.test/api/v1',
    token: () => token,
    locale: () => 'ru',
    adapter: adapter,
    onUnauthorized: onUnauthorized,
    retryDelays: const [Duration.zero, Duration.zero],
  );

  test('unwraps the success envelope and sends auth + locale headers', () async {
    final adapter = FakeAdapter([
      (
        200,
        {
          'success': true,
          'data': [
            {'id': 'w1'},
          ],
          'meta': {
            'totals': [
              {'currency': 'UZS', 'total': '10.00'},
            ],
          },
        },
      ),
    ]);
    final result = await client(adapter).get('/wallets');

    expect(result.list.single['id'], 'w1');
    expect(result.meta['totals'], isA<List<Object?>>());
    final headers = adapter.requests.single.headers;
    expect(headers['Authorization'], 'Bearer tok');
    expect(headers['Accept-Language'], 'ru');
    expect(headers.containsKey('Idempotency-Key'), isFalse);
  });

  test('maps the validation error envelope', () async {
    final adapter = FakeAdapter([
      (
        422,
        {
          'success': false,
          'error': {
            'code': 'VALIDATION_FAILED',
            'message': 'Ошибка',
            'fields': {
              'amount': ['Слишком мало'],
            },
          },
        },
      ),
    ]);
    final error = await client(adapter).post('/transactions', body: {}).then<Object?>((_) => null, onError: (Object e) => e);

    expect(error, isA<ApiException>());
    final e = error! as ApiException;
    expect(e.kind, ApiErrorKind.validation);
    expect(e.code, 'VALIDATION_FAILED');
    expect(e.message, 'Ошибка');
    expect(e.fieldError('amount'), 'Слишком мало');
  });

  test('401 fires onUnauthorized', () async {
    var fired = 0;
    final adapter = FakeAdapter([
      (
        401,
        {
          'success': false,
          'error': {'code': 'UNAUTHENTICATED', 'message': 'x'},
        },
      ),
    ]);
    await expectLater(client(adapter, onUnauthorized: () => fired++).get('/auth/me'), throwsA(isA<ApiException>()));
    expect(fired, 1);
  });

  test('wrong password (INVALID_CREDENTIALS, also 401) does not end the session', () async {
    var fired = 0;
    final adapter = FakeAdapter([
      (
        401,
        {
          'success': false,
          'error': {'code': 'INVALID_CREDENTIALS', 'message': 'x'},
        },
      ),
    ]);
    await expectLater(client(adapter, onUnauthorized: () => fired++).post('/auth/login'), throwsA(isA<ApiException>()));
    expect(fired, 0);
  });

  test('connection failures are retried with the SAME idempotency key', () async {
    final adapter = FakeAdapter([
      DioExceptionType.connectionError,
      DioExceptionType.connectionError,
      (
        201,
        {
          'success': true,
          'data': {'id': 't1'},
        },
      ),
    ]);
    final result = await client(adapter).post('/transactions', body: {'amount': '1.00'});

    expect(result.map['id'], 't1');
    expect(adapter.requests, hasLength(3));
    final keys = adapter.requests.map((r) => r.headers['Idempotency-Key']).toSet();
    expect(keys, hasLength(1));
    expect(keys.single, isNotNull);
  });

  test('gives up after the retry budget and reports a network error', () async {
    final adapter = FakeAdapter([DioExceptionType.connectionError, DioExceptionType.connectionError, DioExceptionType.connectionError]);
    await expectLater(client(adapter).get('/wallets'), throwsA(isA<ApiException>().having((e) => e.kind, 'kind', ApiErrorKind.network)));
  });

  test('kindFor maps statuses', () {
    expect(ApiException.kindFor(404, 'NOT_FOUND'), ApiErrorKind.notFound);
    expect(ApiException.kindFor(409, 'CONFLICT'), ApiErrorKind.conflict);
    expect(ApiException.kindFor(403, 'PLAN_LIMIT_REACHED'), ApiErrorKind.forbidden);
    expect(ApiException.kindFor(429, null), ApiErrorKind.rateLimited);
    expect(ApiException.kindFor(503, null), ApiErrorKind.server);
  });
}
