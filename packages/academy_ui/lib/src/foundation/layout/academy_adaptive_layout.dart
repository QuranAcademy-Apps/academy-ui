import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'academy_foldable_layout.dart';

/// Geometry for the current window. Screens use capabilities, never device
/// sizes. Read only the MediaQuery aspects needed for content and controls.
class AcademyAdaptiveLayout {
  const AcademyAdaptiveLayout._(
    this._window,
    this.size,
    this._padding,
    this._view,
  );

  factory AcademyAdaptiveLayout.of(BuildContext context) =>
      AcademyAdaptiveLayout._(
        AcademyFoldableLayout.of(context),
        MediaQuery.sizeOf(context),
        MediaQuery.paddingOf(context),
        MediaQuery.viewPaddingOf(context),
      );

  factory AcademyAdaptiveLayout.resolve(TargetPlatform platform, Size size) =>
      AcademyAdaptiveLayout._(
        AcademyFoldableLayout.resolve(platform, size, const []),
        size,
        EdgeInsets.zero,
        EdgeInsets.zero,
      );

  final AcademyFoldableLayout _window;
  final Size size;
  final EdgeInsets _padding;
  final EdgeInsets _view;

  static bool spreadOf(BuildContext context) =>
      AcademyFoldableLayout.of(context).spread;

  /// Lazy and externally controlled menus keep ownership of their controller.
  static Key? menuKeyOf(BuildContext context) =>
      AcademyFoldableLayout.of(context).isDuo
      ? ValueKey(MediaQuery.sizeOf(context))
      : null;

  /// Mirror the status margin once for controls, leaving the underlying
  /// canvas untouched. Keep the scope mounted through folds and rotations.
  static Widget balancedChrome(BuildContext context, Widget child) {
    final window = AcademyFoldableLayout.of(context);
    if (!window.isDuo) return child;
    final data = MediaQuery.of(context);
    final padding = window.balancedPadding(data.padding);
    return MediaQuery(
      data: padding == data.padding ? data : data.copyWith(padding: padding),
      child: child,
    );
  }

  bool get spread => _window.spread;
  bool get largeControls => !_window.isDuo && size.shortestSide >= 600;
  bool get sideControls => _window == AcademyFoldableLayout.cover;
  bool get compactHeader => _window == AcademyFoldableLayout.portrait;
  double get headerEnd =>
      compactHeader ? AcademyFoldableLayout.portraitClockWidth : 0;
  bool get hasStatusColumn => _window.usesSideStatus;
  bool get explicitSettings => hasStatusColumn || compactHeader;
  bool get stableSurface => _window.isDuo;
  EdgeInsets get safePadding => _window.balancedPadding(_padding);

  double get _left => math.max(_padding.left, _view.left);
  double get _right => math.max(_padding.right, _view.right);
  double get sideWidth =>
      sideControls ? math.max(AcademyFoldableLayout.coverStrip, _right) : 0;

  /// Keep the outer display's status column on one side only. A window
  /// already excluding the status area has no additional minimum inset.
  EdgeInsets get contentInsets {
    if (!hasStatusColumn) return EdgeInsets.zero;
    if (sideControls) return EdgeInsets.only(left: _left, right: sideWidth);
    final minimum = _window.statusInset(size);
    return EdgeInsets.symmetric(
      horizontal: math.max(minimum, math.max(_left, _right)),
    );
  }

  EdgeInsets get dockInsets => hasStatusColumn
      ? contentInsets
      : EdgeInsets.symmetric(horizontal: math.max(_left, _right));

  bool get book => _window == AcademyFoldableLayout.book;
  double get horizontalInset => math.max(_left, _right);
}
