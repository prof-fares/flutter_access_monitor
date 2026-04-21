import 'dart:math' as math;
import 'package:flutter/painting.dart';

/// WCAG 2.1 colour-contrast utilities.
///
/// Reference: https://www.w3.org/TR/WCAG21/#contrast-minimum
class ColorUtils {
  ColorUtils._();

  // ── WCAG thresholds ──────────────────────────────────────────────────────

  /// Minimum contrast for normal text under WCAG AA (1.4.3).
  static const double aaNormal = 4.5;

  /// Minimum contrast for large text under WCAG AA (1.4.3).
  static const double aaLarge = 3.0;

  /// Minimum contrast for normal text under WCAG AAA (1.4.6).
  static const double aaaNormal = 7.0;

  /// Minimum contrast for large text under WCAG AAA (1.4.6).
  static const double aaaLarge = 4.5;

  // ── Core calculations ────────────────────────────────────────────────────

  /// WCAG relative luminance of [color].
  ///
  /// Returns a value in [0, 1] where 0 is pure black and 1 is pure white.
  static double relativeLuminance(Color color) {
    final double r = _lin(color.red / 255.0);
    final double g = _lin(color.green / 255.0);
    final double b = _lin(color.blue / 255.0);
    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
  }

  static double _lin(double c) {
    return c <= 0.03928
        ? c / 12.92
        : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  }

  /// WCAG contrast ratio between [foreground] and [background].
  ///
  /// Range: 1:1 (identical) → 21:1 (black on white).
  /// Semi-transparent foregrounds are pre-blended over [background].
  static double contrastRatio(Color foreground, Color background) {
    final Color blended = _blend(foreground, background);
    final double l1 = relativeLuminance(blended);
    final double l2 = relativeLuminance(background);
    final double lighter = math.max(l1, l2);
    final double darker = math.min(l1, l2);
    return (lighter + 0.05) / (darker + 0.05);
  }

  /// Alpha-composites [fg] over the opaque [bg].
  static Color _blend(Color fg, Color bg) {
    if (fg.alpha == 255) return fg;
    final double a = fg.alpha / 255.0;
    return Color.fromARGB(
      255,
      (fg.red * a + bg.red * (1 - a)).round().clamp(0, 255),
      (fg.green * a + bg.green * (1 - a)).round().clamp(0, 255),
      (fg.blue * a + bg.blue * (1 - a)).round().clamp(0, 255),
    );
  }

  // ── Suggestions ──────────────────────────────────────────────────────────

  /// Returns the nearest colour to [fg] that achieves [targetRatio] against
  /// [bg], by progressively darkening then lightening [fg].
  ///
  /// Falls back to pure black (#000000) if no solution is found.
  static Color suggestForeground(Color fg, Color bg, double targetRatio) {
    // Try darkening
    Color attempt = fg;
    for (int i = 0; i < 255; i++) {
      if (contrastRatio(attempt, bg) >= targetRatio) return attempt;
      attempt = Color.fromARGB(
        attempt.alpha,
        (attempt.red * 0.94).round().clamp(0, 255),
        (attempt.green * 0.94).round().clamp(0, 255),
        (attempt.blue * 0.94).round().clamp(0, 255),
      );
    }
    // Try lightening from original
    attempt = fg;
    for (int i = 0; i < 255; i++) {
      if (contrastRatio(attempt, bg) >= targetRatio) return attempt;
      attempt = Color.fromARGB(
        attempt.alpha,
        (attempt.red + (255 - attempt.red) * 0.06).round().clamp(0, 255),
        (attempt.green + (255 - attempt.green) * 0.06).round().clamp(0, 255),
        (attempt.blue + (255 - attempt.blue) * 0.06).round().clamp(0, 255),
      );
    }
    return const Color(0xFF000000);
  }

  /// Converts a [Color] to a CSS hex string, e.g. "#1A2B3C".
  static String toHex(Color color) {
    return '#${color.value.toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';
  }
}
