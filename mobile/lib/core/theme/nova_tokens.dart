import 'package:flutter/animation.dart';

/// Spacing, radius and motion tokens (docs/DESIGN_SYSTEM.md §4–5).
abstract final class NovaSpace {
  static const double xs = 4;
  static const double s = 8;
  static const double m = 12;
  static const double l = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double x3 = 32;
  static const double x4 = 40;
  static const double x5 = 56;

  /// Horizontal screen padding (phone).
  static const double screen = 20;

  /// Max content width on web / tablet.
  static const double maxContentWidth = 720;
}

abstract final class NovaRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double full = 999;
}

abstract final class NovaMotion {
  static const fast = Duration(milliseconds: 150);
  static const base = Duration(milliseconds: 250);
  static const slow = Duration(milliseconds: 400);
  static const number = Duration(milliseconds: 600);

  static const fastCurve = Curves.easeOut;
  static const baseCurve = Curves.easeOutCubic;
  static const slowCurve = Curves.easeInOutCubicEmphasized;
  static const numberCurve = Curves.easeOutExpo;
}
