import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// CaterPro design system: colour palette, spacing, radii and formatting.
/// Everything in the UI should pull from here so light and dark stay in sync.
class CpPalette {
  const CpPalette._({
    required this.dark,
    required this.bg,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.ink,
    required this.muted,
    required this.faint,
    required this.brand,
    required this.onBrand,
    required this.brandSoft,
    required this.hero,
    required this.heroEnd,
    required this.success,
    required this.warning,
    required this.danger,
    required this.info,
    required this.gold,
  });

  final bool dark;
  final Color bg, surface, surfaceAlt, border;
  final Color ink, muted, faint;
  final Color brand, onBrand, brandSoft;
  final Color hero, heroEnd;
  final Color success, warning, danger, info, gold;

  static const CpPalette light = CpPalette._(
    dark: false,
    bg: Color(0xFFF6F7F9),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF1F3F6),
    border: Color(0xFFE5E8EC),
    ink: Color(0xFF0F172A),
    muted: Color(0xFF5B6779),
    faint: Color(0xFF8A94A4),
    brand: Color(0xFF0B6B4F),
    onBrand: Color(0xFFFFFFFF),
    brandSoft: Color(0xFFE6F3EE),
    hero: Color(0xFF0F1F2E),
    heroEnd: Color(0xFF16344A),
    success: Color(0xFF127A56),
    warning: Color(0xFFB7791F),
    danger: Color(0xFFC03A2B),
    info: Color(0xFF2F5FD0),
    gold: Color(0xFFC9A24B),
  );

  static const CpPalette night = CpPalette._(
    dark: true,
    bg: Color(0xFF0A0E13),
    surface: Color(0xFF121820),
    surfaceAlt: Color(0xFF1A222C),
    border: Color(0xFF263040),
    ink: Color(0xFFF1F4F8),
    muted: Color(0xFF9AA7B8),
    faint: Color(0xFF6E7B8D),
    brand: Color(0xFF4CD9A6),
    onBrand: Color(0xFF06241A),
    brandSoft: Color(0xFF12302A),
    hero: Color(0xFF162636),
    heroEnd: Color(0xFF0E1A26),
    success: Color(0xFF4CD9A6),
    warning: Color(0xFFE8B057),
    danger: Color(0xFFF0877A),
    info: Color(0xFF7DA2F5),
    gold: Color(0xFFE2C070),
  );

  static CpPalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? night : light;

  Color tint(Color c, [double opacity = .12]) => c.withOpacity(dark ? opacity + .04 : opacity);
}

/// 4pt based spacing scale.
class CpSpace {
  static const double xs = 4, s = 8, m = 12, l = 16, xl = 20, xxl = 24, x3 = 32;
  static const double pagePad = 20;
}

/// Corner radii used across the app (kept deliberately modest and consistent).
class CpRadius {
  static const double chip = 999, field = 14, card = 18, hero = 24, sheet = 26;
}

/// Typography helpers built on the app text theme.
class CpText {
  static TextStyle title(BuildContext c) => TextStyle(color: CpPalette.of(c).ink, fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -.8, height: 1.1);
  static TextStyle h2(BuildContext c) => TextStyle(color: CpPalette.of(c).ink, fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -.3);
  static TextStyle body(BuildContext c) => TextStyle(color: CpPalette.of(c).ink, fontSize: 14, fontWeight: FontWeight.w500);
  static TextStyle caption(BuildContext c) => TextStyle(color: CpPalette.of(c).muted, fontSize: 12, fontWeight: FontWeight.w500);
  static TextStyle overline(BuildContext c) => TextStyle(color: CpPalette.of(c).faint, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.1);
  static TextStyle amount(BuildContext c, {double size = 18, Color? color}) => TextStyle(color: color ?? CpPalette.of(c).ink, fontSize: size, fontWeight: FontWeight.w800, letterSpacing: -.5, fontFeatures: const [FontFeature.tabularFigures()]);
}

final NumberFormat _inr = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

/// Display-only money formatting (Indian digit grouping). Never used in calculations.
String cpMoney(double value) => _inr.format(value);

const List<String> cpMonths = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
String cpMonthShort(int month) => cpMonths[month - 1].substring(0, 3);
