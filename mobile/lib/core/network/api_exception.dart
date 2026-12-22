/// Every failure of an API call, mapped from the server's error envelope (docs/API.md §1.3)
/// or from the transport. UI code switches on [kind]/[code], never on HTTP internals.
enum ApiErrorKind { network, server, unauthenticated, validation, notFound, conflict, forbidden, rateLimited, unknown }

class ApiException implements Exception {
  const ApiException({required this.kind, this.code, this.message, this.statusCode, this.fields = const {}, this.details = const {}});

  final ApiErrorKind kind;

  /// Server error code, e.g. VALIDATION_FAILED, PLAN_LIMIT_REACHED.
  final String? code;

  /// Already localized by the server (Accept-Language); null for transport errors.
  final String? message;
  final int? statusCode;
  final Map<String, List<String>> fields;
  final Map<String, Object?> details;

  String? fieldError(String field) => fields[field]?.first;

  static ApiErrorKind kindFor(int? status, String? code) {
    return switch ((status, code)) {
      (_, 'UNAUTHENTICATED') || (401, _) => ApiErrorKind.unauthenticated,
      (_, 'VALIDATION_FAILED') || (422, _) => ApiErrorKind.validation,
      (404, _) => ApiErrorKind.notFound,
      (409, _) => ApiErrorKind.conflict,
      (403, _) => ApiErrorKind.forbidden,
      (429, _) => ApiErrorKind.rateLimited,
      // A deliberate "not available yet" (e.g. payments): show the server's own, translated message.
      (_, 'NOT_IMPLEMENTED') || (501, _) => ApiErrorKind.unknown,
      (final int s?, _) when s >= 500 => ApiErrorKind.server,
      _ => ApiErrorKind.unknown,
    };
  }

  @override
  String toString() => 'ApiException($kind, $code, $statusCode, $message)';
}
