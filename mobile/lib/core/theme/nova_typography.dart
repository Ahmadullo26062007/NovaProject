import 'package:flutter/material.dart';

/// Type scale (docs/DESIGN_SYSTEM.md §3). Fonts are bundled variable fonts, so the weight is
/// set both as [FontWeight] (fallback) and as a `wght` [FontVariation] (actual rendering).
abstract final class NovaTypography {
  static const display = 'Manrope';
  static const text = 'Inter';

  static TextStyle _style(String family, double size, double height, int weight, {double spacing = 0}) {
    return TextStyle(
      fontFamily: family,
      fontSize: size,
      height: height / size,
      fontWeight: FontWeight.values[(weight ~/ 100) - 1],
      fontVariations: [FontVariation.weight(weight.toDouble())],
      letterSpacing: spacing,
    );
  }

  /// Big balance figures — tabular digits so numbers don't jump while animating.
  static final balance = _style(display, 40, 44, 800).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  static TextTheme textTheme(Color primary, Color secondary) {
    final theme = TextTheme(
      displaySmall: _style(display, 40, 44, 800),
      headlineLarge: _style(display, 28, 34, 700),
      headlineMedium: _style(display, 22, 28, 700),
      headlineSmall: _style(display, 19, 24, 700),
      titleLarge: _style(text, 17, 22, 600),
      titleMedium: _style(text, 15, 20, 600),
      titleSmall: _style(text, 13, 18, 600),
      bodyLarge: _style(text, 15, 22, 400),
      bodyMedium: _style(text, 15, 22, 400),
      bodySmall: _style(text, 13, 18, 400),
      labelLarge: _style(text, 15, 20, 600),
      labelMedium: _style(text, 12, 16, 600, spacing: 0.24),
      labelSmall: _style(text, 11, 14, 600, spacing: 0.22),
    ).apply(bodyColor: primary, displayColor: primary);

    // Secondary text keeps its own colour (apply() would overwrite it).
    return theme.copyWith(bodySmall: theme.bodySmall!.copyWith(color: secondary));
  }

  /// Amounts in lists: tabular figures, aligned in columns.
  static TextStyle amount(TextStyle base) => base.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}
