import 'dart:math' as math;
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Window roles, independent of status bar visibility. Limit iOS matching to
/// known Duo surfaces, including the older SDK's narrower compatibility window.
enum AcademyFoldableLayout {
  standard,
  cover,
  rotatedCover,
  portrait,
  wide,
  book;

  static const double coverStrip = 84;
  static const double statusWidth = 85;
  static const double portraitClockWidth = 124;
  static const double sideTop = 164;
  static const double sideEnd = 6;

  static AcademyFoldableLayout of(BuildContext context) => resolve(
    defaultTargetPlatform,
    MediaQuery.sizeOf(context),
    defaultTargetPlatform == TargetPlatform.android
        ? MediaQuery.displayFeaturesOf(context)
        : const [],
  );

  static AcademyFoldableLayout resolve(
    TargetPlatform platform,
    Size size,
    Iterable<DisplayFeature> features,
  ) {
    if (kIsWeb) return standard;
    if (platform == TargetPlatform.iOS) {
      if (size == const Size(466, 678)) return cover;
      if (size == const Size(678, 466)) return rotatedCover;
      if (size == const Size(669, 951)) return portrait;
      if (size == const Size(951, 669) || size == const Size(871, 669)) {
        return wide;
      }
    }
    if (platform == TargetPlatform.android &&
        size.width >= 700 &&
        size.height >= 480 &&
        features.any(
          (f) =>
              f.type == DisplayFeatureType.fold &&
              f.state == DisplayFeatureState.postureFlat &&
              f.bounds.width == 0 &&
              f.bounds.height >= size.height * .9 &&
              (f.bounds.center.dx - size.width / 2).abs() <= size.width * .1,
        )) {
      return book;
    }
    return standard;
  }

  bool get spread => this == wide || this == book;

  bool get isDuo => switch (this) {
    cover || rotatedCover || portrait || wide => true,
    standard || book => false,
  };

  bool get usesSideStatus => this == cover || this == wide;

  /// Center content on the open display without narrowing the cover.
  EdgeInsets balancedPadding(EdgeInsets padding) =>
      this == wide && padding.left < padding.right
      ? padding.copyWith(left: padding.right)
      : padding;

  double statusInset(Size size) => switch (this) {
    cover => coverStrip,
    wide when size.width == 951 => statusWidth,
    _ => 0.0,
  };

  /// Apply before routes consume safe insets. A child SafeArea can still
  /// remove the inset once. Never force it back into nested content.
  static MediaQueryData protectStatus(MediaQueryData data) {
    final layout = resolve(
      defaultTargetPlatform,
      data.size,
      data.displayFeatures,
    );
    final right = layout.statusInset(data.size);
    if (right == 0) return data;
    EdgeInsets protect(EdgeInsets value) =>
        value.copyWith(right: math.max(right, value.right));
    return data.copyWith(
      padding: protect(data.padding),
      viewPadding: protect(data.viewPadding),
    );
  }
}
