import 'package:flutter_test/flutter_test.dart';
import 'package:nova/core/observability/error_reporting.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

void main() {
  test('off without a DSN', () => expect(ErrorReporting.enabled, isFalse));

  test('events lose user and request data', () {
    final event = SentryEvent(
      user: SentryUser(id: 'u1', email: 'a@b.uz'),
      request: SentryRequest(url: 'https://api/notes/search?q=pasport', data: {'amount': '100.00'}),
    );
    final out = ErrorReporting.scrub(event, Hint())!;
    expect(out.user, isNull);
    expect(out.request, isNull);
  });

  test('http and console breadcrumbs are dropped', () {
    expect(ErrorReporting.scrubBreadcrumb(Breadcrumb.http(url: Uri.parse('https://api/x?q=1'), method: 'GET'), Hint()), isNull);
    expect(ErrorReporting.scrubBreadcrumb(Breadcrumb(category: 'console', message: 'secret'), Hint()), isNull);
    final nav = Breadcrumb(category: 'navigation', message: '/money');
    expect(ErrorReporting.scrubBreadcrumb(nav, Hint()), same(nav));
  });
}
