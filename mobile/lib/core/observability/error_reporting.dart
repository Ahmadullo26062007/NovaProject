import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import '../config/env.dart';

/// Crash reporting (stage 21). Off unless built with --dart-define=SENTRY_DSN=…
/// Never sends personal data: no user, no request bodies, no screenshots, no URLs with queries.
abstract final class ErrorReporting {
  static const dsn = String.fromEnvironment('SENTRY_DSN');
  static const environment = String.fromEnvironment('NOVA_ENV', defaultValue: 'beta');

  static bool get enabled => dsn.isNotEmpty;

  static Future<void> run(Widget Function() app) async {
    if (!enabled) {
      runApp(app());
      return;
    }
    await SentryFlutter.init((o) {
      o
        ..dsn = dsn
        ..environment = environment
        ..release = 'nova@${Env.appVersion}'
        ..sendDefaultPii = false
        ..attachScreenshot = false
        ..attachViewHierarchy = false
        ..tracesSampleRate = 0
        ..beforeSend = scrub
        ..beforeBreadcrumb = scrubBreadcrumb;
    }, appRunner: () => runApp(app()));
  }

  static SentryEvent? scrub(SentryEvent event, Hint hint) {
    event
      ..user = null
      ..request = null;
    return event;
  }

  /// Keeps navigation and lifecycle crumbs; drops anything carrying free-form data (HTTP, console).
  static Breadcrumb? scrubBreadcrumb(Breadcrumb? crumb, Hint hint) {
    if (crumb == null) return null;
    if (crumb.category == 'http' || crumb.category == 'console' || crumb.type == 'http') return null;
    return crumb;
  }
}
