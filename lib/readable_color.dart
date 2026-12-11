import 'package:flutter/material.dart';

/// Contrast ratio between two colours, from 1 (identical) to 21 (black on
/// white), as defined by WCAG.
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

/// Returns [color] unchanged when it is readable on [background] (at least
/// [minContrast]); otherwise the same hue made lighter (on dark backgrounds)
/// or darker (on light ones) until it reaches [target].
///
/// Several themes use their dark brand colour, or a pale yellow, as accent
/// text, which disappears on their own cards. This keeps the accent where it
/// already works and makes it comfortably readable where it doesn't.
Color readableOn(Color color, Color background,
    {double minContrast = 3.0, double target = 4.5}) {
  if (contrastRatio(color, background) >= minContrast) return color;
  if (target < minContrast) target = minContrast;

  final lighten = background.computeLuminance() < 0.5;
  var hsl = HSLColor.fromColor(color);
  for (var i = 0; i < 50; i++) {
    final l = (hsl.lightness + (lighten ? 0.02 : -0.02)).clamp(0.0, 1.0);
    hsl = hsl.withLightness(l);
    final candidate = hsl.toColor();
    if (contrastRatio(candidate, background) >= target) return candidate;
    if (l == 0.0 || l == 1.0) break;
  }
  return lighten ? Colors.white : Colors.black;
}

/// The background a Material 3 [Card] is drawn with in the current theme.
Color cardBackground(BuildContext context) {
  final theme = Theme.of(context);
  return theme.cardTheme.color ?? theme.colorScheme.surfaceContainerLow;
}

extension ReadableColor on Color {
  /// This colour, adjusted if needed to be readable on a card.
  Color onCard(BuildContext context) =>
      readableOn(this, cardBackground(context));

  /// This colour, adjusted if needed to be readable on colorScheme.surface,
  /// which the record and summary tiles are drawn with.
  Color onSurface(BuildContext context) =>
      readableOn(this, Theme.of(context).colorScheme.surface);

  /// This colour, adjusted if needed to be readable on the page background.
  Color onPage(BuildContext context) =>
      readableOn(this, Theme.of(context).scaffoldBackgroundColor);
}
