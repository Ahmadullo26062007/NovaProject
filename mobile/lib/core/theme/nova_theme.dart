import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'nova_colors.dart';
import 'nova_tokens.dart';
import 'nova_typography.dart';

/// Material 3 themes built from NOVA tokens.
abstract final class NovaTheme {
  static ThemeData light() => _build(Brightness.light, NovaColors.light);

  static ThemeData dark() => _build(Brightness.dark, NovaColors.dark);

  static ThemeData _build(Brightness brightness, NovaColors c) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(seedColor: NovaBrand.indigo, brightness: brightness).copyWith(
      primary: NovaBrand.indigo,
      onPrimary: Colors.white,
      secondary: NovaBrand.cyan,
      tertiary: NovaBrand.solar,
      error: c.error,
      surface: c.surface,
      onSurface: c.textPrimary,
      onSurfaceVariant: c.textSecondary,
      outline: c.border,
      outlineVariant: c.border,
      surfaceContainerLowest: c.canvas,
      surfaceContainerLow: c.surface,
      surfaceContainer: c.surface,
      surfaceContainerHigh: c.elevated,
      surfaceContainerHighest: c.elevated,
    );
    final text = NovaTypography.textTheme(c.textPrimary, c.textSecondary);
    final inputRadius = BorderRadius.circular(NovaRadius.md);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.canvas,
      canvasColor: c.canvas,
      fontFamily: NovaTypography.text,
      textTheme: text,
      extensions: [c],
      // InkRipple shows at once and reads on dark surfaces; InkSparkle was faint and its shader
      // made the first taps lag.
      splashFactory: InkRipple.splashFactory,
      splashColor: NovaBrand.indigo.withValues(alpha: isDark ? 0.22 : 0.14),
      highlightColor: NovaBrand.indigo.withValues(alpha: isDark ? 0.10 : 0.06),
      dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: c.canvas,
        foregroundColor: c.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.headlineSmall,
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NovaRadius.lg),
          side: isDark ? BorderSide(color: c.border) : BorderSide.none,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? c.elevated : c.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: NovaSpace.l, vertical: 14),
        hintStyle: text.bodyMedium!.copyWith(color: c.textTertiary),
        labelStyle: text.bodyMedium!.copyWith(color: c.textSecondary),
        border: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: c.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: c.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: const BorderSide(color: NovaBrand.indigo, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: c.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: inputRadius,
          borderSide: BorderSide(color: c.error, width: 2),
        ),
        errorStyle: text.bodySmall!.copyWith(color: c.error),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.surface,
        indicatorColor: NovaBrand.indigo.withValues(alpha: isDark ? 0.24 : 0.12),
        elevation: 0,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelMedium!.copyWith(color: states.contains(WidgetState.selected) ? NovaBrand.indigo : c.textTertiary),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(color: states.contains(WidgetState.selected) ? NovaBrand.indigo : c.textTertiary),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.elevated,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(NovaRadius.xl))),
      ),
      // Selected chips: brand tint and border, no checkmark (the grey default read as disabled).
      chipTheme: ChipThemeData(
        showCheckmark: false,
        backgroundColor: c.surface,
        selectedColor: NovaBrand.indigo.withValues(alpha: isDark ? 0.24 : 0.12),
        disabledColor: c.surface,
        side: WidgetStateBorderSide.resolveWith(
          (states) => BorderSide(color: states.contains(WidgetState.selected) ? NovaBrand.indigo : c.border),
        ),
        labelStyle: text.labelLarge!.copyWith(
          color: WidgetStateColor.resolveWith((states) => states.contains(WidgetState.selected) ? NovaBrand.indigo : c.textPrimary),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(NovaRadius.md)),
        padding: const EdgeInsets.symmetric(horizontal: NovaSpace.s, vertical: NovaSpace.s),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.selected) ? NovaBrand.indigo.withValues(alpha: isDark ? 0.24 : 0.12) : Colors.transparent,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected) ? NovaBrand.indigo : c.textPrimary,
          ),
          side: WidgetStatePropertyAll(BorderSide(color: c.border)),
          textStyle: WidgetStatePropertyAll(text.labelLarge),
          padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: NovaSpace.s, vertical: NovaSpace.m)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: c.elevated,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NovaRadius.md),
          side: BorderSide(color: c.border),
        ),
        textStyle: text.bodyLarge,
      ),
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(c.elevated),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(NovaRadius.md),
              side: BorderSide(color: c.border),
            ),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(NovaRadius.md)),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder(), TargetPlatform.iOS: CupertinoPageTransitionsBuilder()},
      ),
    );
  }
}
