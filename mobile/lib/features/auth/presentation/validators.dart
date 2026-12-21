import '../../../core/l10n/l10n.dart';

/// Client-side checks mirroring the backend rules (docs/API.md §2.2), so users get
/// instant feedback; the server stays the source of truth.
abstract final class AuthValidators {
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _phoneChars = RegExp(r'^[\d\s\-()+]+$');

  static String? required(AppLocalizations l10n, String? v) => (v == null || v.trim().isEmpty) ? l10n.fieldRequired : null;

  static String? identifier(AppLocalizations l10n, String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return l10n.fieldRequired;
    if (value.contains('@')) return _email.hasMatch(value) ? null : l10n.identifierInvalid;
    if (!_phoneChars.hasMatch(value)) return l10n.identifierInvalid;
    final digits = value.replaceAll(RegExp(r'\D'), '').length;
    return digits >= 9 && digits <= 15 ? null : l10n.identifierInvalid;
  }

  static String? name(AppLocalizations l10n, String? v) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return l10n.fieldRequired;
    return value.length < 2 ? l10n.nameTooShort : null;
  }

  /// Password::min(8)->letters()->numbers()
  static String? password(AppLocalizations l10n, String? v) {
    final value = v ?? '';
    if (value.isEmpty) return l10n.fieldRequired;
    final ok = value.length >= 8 && RegExp(r'\p{L}', unicode: true).hasMatch(value) && RegExp(r'\d').hasMatch(value);
    return ok ? null : l10n.passwordTooWeak;
  }

  static String? otp(AppLocalizations l10n, String? v) => RegExp(r'^\d{6}$').hasMatch(v ?? '') ? null : l10n.otpCodeInvalid;
}
