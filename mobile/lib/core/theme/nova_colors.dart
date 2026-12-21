import 'package:flutter/material.dart';

/// Colour tokens from docs/DESIGN_SYSTEM.md §2.
abstract final class NovaBrand {
  static const indigo = Color(0xFF5B5BF7);
  static const violet = Color(0xFF8B5CF6);
  static const cyan = Color(0xFF22D3C5);
  static const solar = Color(0xFFFFB547);

  static const aurora = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [indigo, violet, cyan],
    stops: [0, 0.55, 1],
  );

  /// Category palette (12 colours).
  static const categories = <Color>[
    Color(0xFF5B5BF7),
    Color(0xFF8B5CF6),
    Color(0xFFEC4899),
    Color(0xFFF43F5E),
    Color(0xFFF97316),
    Color(0xFFF59E0B),
    Color(0xFF84CC16),
    Color(0xFF10B981),
    Color(0xFF14B8A6),
    Color(0xFF06B6D4),
    Color(0xFF3B82F6),
    Color(0xFF64748B),
  ];
}

/// Neutral + semantic colours that differ between light and dark, exposed as a ThemeExtension
/// so widgets read `context.nova.income` instead of hard-coding hex values.
@immutable
class NovaColors extends ThemeExtension<NovaColors> {
  const NovaColors({
    required this.canvas,
    required this.surface,
    required this.elevated,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.income,
    required this.expense,
    required this.warning,
    required this.info,
    required this.success,
    required this.error,
  });

  final Color canvas;
  final Color surface;
  final Color elevated;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color income;
  final Color expense;
  final Color warning;
  final Color info;
  final Color success;
  final Color error;

  static const light = NovaColors(
    canvas: Color(0xFFF6F7FB),
    surface: Color(0xFFFFFFFF),
    elevated: Color(0xFFFFFFFF),
    border: Color(0xFFE6E8F0),
    textPrimary: Color(0xFF0E1120),
    textSecondary: Color(0xFF5A6078),
    textTertiary: Color(0xFF8A90A8),
    income: Color(0xFF12A866),
    expense: Color(0xFFE5484D),
    warning: Color(0xFFE59A1A),
    info: Color(0xFF3B82F6),
    success: Color(0xFF12A866),
    error: Color(0xFFE5484D),
  );

  static const dark = NovaColors(
    canvas: Color(0xFF0B0D17),
    surface: Color(0xFF141726),
    elevated: Color(0xFF1C2033),
    border: Color(0xFF262B40),
    textPrimary: Color(0xFFF2F4FF),
    textSecondary: Color(0xFFA3A9C2),
    textTertiary: Color(0xFF6E7491),
    income: Color(0xFF2BD98A),
    expense: Color(0xFFFF6B70),
    warning: Color(0xFFFFB547),
    info: Color(0xFF60A5FA),
    success: Color(0xFF2BD98A),
    error: Color(0xFFFF6B70),
  );

  @override
  NovaColors copyWith({
    Color? canvas,
    Color? surface,
    Color? elevated,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? income,
    Color? expense,
    Color? warning,
    Color? info,
    Color? success,
    Color? error,
  }) {
    return NovaColors(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      elevated: elevated ?? this.elevated,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      income: income ?? this.income,
      expense: expense ?? this.expense,
      warning: warning ?? this.warning,
      info: info ?? this.info,
      success: success ?? this.success,
      error: error ?? this.error,
    );
  }

  @override
  NovaColors lerp(NovaColors? other, double t) {
    if (other == null) return this;
    return NovaColors(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      elevated: Color.lerp(elevated, other.elevated, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      income: Color.lerp(income, other.income, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      info: Color.lerp(info, other.info, t)!,
      success: Color.lerp(success, other.success, t)!,
      error: Color.lerp(error, other.error, t)!,
    );
  }
}

extension NovaThemeContext on BuildContext {
  NovaColors get nova => Theme.of(this).extension<NovaColors>()!;
}
