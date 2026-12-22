import 'package:flutter_test/flutter_test.dart';
import 'package:nova/core/config/env.dart';

void main() {
  final page = Uri.parse('https://app.nova.uz/money/transactions?x=1#top');

  test('a defined API URL always wins', () {
    expect(Env.resolveApiUrl(defined: 'https://api.test/api/v1', web: true, release: true, page: page), 'https://api.test/api/v1');
  });

  test('a release web build calls the API on its own domain', () {
    expect(Env.resolveApiUrl(defined: '', web: true, release: true, page: page), 'https://app.nova.uz/api/v1');
    expect(
      Env.resolveApiUrl(defined: '', web: true, release: true, page: Uri.parse('http://127.0.0.1:8088/')),
      'http://127.0.0.1:8088/api/v1',
    );
  });

  test('debug web uses the local backend', () {
    expect(Env.resolveApiUrl(defined: '', web: true, release: false, page: page), 'http://127.0.0.1:8000/api/v1');
  });
}
