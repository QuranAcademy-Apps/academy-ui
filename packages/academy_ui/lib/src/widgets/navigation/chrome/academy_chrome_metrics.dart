import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../theme/academy_theme.dart';
import '../../../foundation/layout/academy_text_metrics.dart';

// Ported from Quran's app_chrome_bar_metrics.dart and floating_chrome_insets.dart.
const academyChromeBarHeight = AcademyTokens.target;
/// Equals the fade under the bar (16 in [AcademyPage]): content starts where
/// the fade ends instead of inside it.
const academyChromeContentGap = AcademyTokens.space * 2;
const academyChromeEdgeInset = 8.0;

/// Space above and below the row of a capsule modal header, equal to its sides.
const academyChromeModalHeaderVerticalInset = 14.0;
const academyChromeModalHeaderHeight =
    academyChromeBarHeight + 2 * academyChromeModalHeaderVerticalInset;
double academyEdgeInset(double safe) => math.max(safe, 8);
double academyChromeTopOf(BuildContext context) =>
    academyEdgeInset(MediaQuery.paddingOf(context).top);
double academyChromeHeightOf(BuildContext context, {bool subtitle = false}) =>
    math.max(
      academyChromeBarHeight,
      _chromeLineHeight(
            context,
            AcademyTheme.of(context).textTheme.titleMedium,
          ) +
          (subtitle
              ? _chromeLineHeight(
                  context,
                  AcademyTheme.of(context).textTheme.bodySmall,
                )
              : 0),
    );
double _chromeLineHeight(BuildContext context, TextStyle style) => math.max(
  (MediaQuery.textScalerOf(context).scale(style.fontSize!) * 1.4)
      .ceilToDouble(),
  academyTextLineHeight(context, style).ceilToDouble(),
);
double academyChromeContentTopOf(BuildContext context) =>
    academyChromeTopOf(context) +
    academyChromeHeightOf(context) +
    academyChromeContentGap;
double academyChromeBottomOf(BuildContext context) {
  final custom = AcademyTheme.of(context).chromeBottomInsetOf;
  if (custom != null) return custom(context);
  return academyEdgeInset(
    math.max(
      MediaQuery.paddingOf(context).bottom,
      MediaQuery.viewPaddingOf(context).bottom,
    ),
  );
}
