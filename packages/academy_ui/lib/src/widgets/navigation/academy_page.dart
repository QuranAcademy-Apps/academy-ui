import 'dart:math' as math;

import '../../foundation/layout/academy_adaptive_layout.dart';
import '../../foundation/localizations/academy_localizations.dart';
import 'chrome/academy_adaptive_chrome.dart';
import 'chrome/academy_chrome.dart';
import 'chrome/academy_chrome_controls.dart';
import 'chrome/academy_chrome_menu_button.dart';
import 'chrome/academy_chrome_metrics.dart';
import 'chrome/academy_tabs.dart';
import '../../foundation/layout/academy_page_insets.dart';

import 'package:cupertino_ui/cupertino_ui.dart';

import '../../theme/academy_theme.dart';

/// Adapted from Quran AppPageScaffold with overlaid chrome and explicit insets;
/// extended from Yalla's page (2026-11-02): custom leading, bar height,
/// subtitle, soft top fade, header background and content width.
class AcademyPage extends StatelessWidget {
  const AcademyPage({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
    this.actions = const [],
    this.leading,
    this.navigationBarHeight,
    this.showBackButton = true,
    this.titleWidget,
    this.subtitle,
    this.softTopFade = false,
    this.resizeToAvoidBottomInset = true,
    this.backgroundColor,
    this.headerBackgroundBuilder,
    this.maxContentWidth = 430,
    this.hasTabBar = false,
    this.bottomGap = 16,
  });
  final String title;
  final Widget child;
  final Widget? trailing;

  /// Discrete commands that can move alongside the system status column.
  /// Use [AcademyChromeSlot] for nonstandard heights. Compound [trailing]
  /// widgets stay in the header unless they explicitly declare a slot.
  final List<Widget> actions;
  final Widget? leading;
  final double? navigationBarHeight;
  final bool showBackButton;
  final Widget? titleWidget;
  final String? subtitle;
  final bool softTopFade;
  final bool resizeToAvoidBottomInset;
  final Color? backgroundColor;

  /// Keeps [AcademyPageInsets.bottomOf] clear of an [AcademyTabScaffold] bar.
  final bool hasTabBar;

  /// Space above the bottom edge of a page without a tab bar.
  final double bottomGap;

  /// Use infinity for pages with photography that fills the viewport.
  final double maxContentWidth;
  final Widget Function(BuildContext context, Widget defaultBackground)?
  headerBackgroundBuilder;

  /// Top edge of the floating header, including the compact status row.
  static double topOf(BuildContext context) =>
      AcademyAdaptiveLayout.of(context).compactHeader
      ? 24.0
      : academyChromeTopOf(context);

  @override
  Widget build(BuildContext context) {
    final layout = AcademyAdaptiveLayout.of(context);
    final top = topOf(context);
    final back =
        leading ??
        (showBackButton && Navigator.of(context).canPop()
            ? AcademyChromeButton(
                icon: AcademyTheme.of(context).icons.back,
                label: AcademyLocalizations.of(context).back,
                onPressed: () => Navigator.maybePop(context),
              )
            : null);
    final bottom = hasTabBar
        ? AcademyFloatingTabBar.bottomObstructionOf(context) + 24
        : academyChromeBottomOf(context) + bottomGap;
    return CupertinoPageScaffold(
      backgroundColor: backgroundColor,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      child: AcademyAdaptiveChrome(
        allowSide: layout.sideControls,
        upper: [
          if (_canMove(back)) back!,
          if (_canMove(trailing)) trailing!,
          ...actions,
        ],
        bottom: bottom,
        builder: (context, side) {
          final end = [
            if (trailing != null && !(side && _canMove(trailing))) trailing!,
            if (!side) ...actions,
          ];
          return SafeArea(
            top: false,
            bottom: false,
            minimum: layout.contentInsets,
            child: _page(
              context,
              top: top,
              bottom: bottom,
              headerEnd: layout.headerEnd,
              leading: side && _canMove(back) ? null : back,
              trailing: switch (end.length) {
                0 => null,
                1 => end.single,
                _ => Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: AcademyTokens.space,
                  children: end,
                ),
              },
            ),
          );
        },
      ),
    );
  }

  static bool _canMove(Widget? button) => switch (button) {
    AcademyChromeSlot() || AcademyChromeMenuButton() => true,
    AcademyChromeGroup(:final actions) => actions.length == 1,
    AcademyChromeButton(:final size) || AcademyChromeBackButton(:final size) =>
      size == null || size <= academyChromeBarHeight,
    _ => false,
  };

  Widget _page(
    BuildContext context, {
    required double top,
    required double bottom,
    required double headerEnd,
    required Widget? leading,
    required Widget? trailing,
  }) {
    final barHeight =
        navigationBarHeight ??
        academyChromeHeightOf(context, subtitle: subtitle != null);
    final edge = Container(
      height:
          top + barHeight + (softTopFade ? academyChromeContentGap : 0) + 16,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AcademyTheme.of(context).scaffoldBackgroundColor,
            AcademyTheme.of(context).scaffoldBackgroundColor
                .withValues(alpha: 0),
          ],
          stops: softTopFade
              ? null
              : [(top + barHeight) / (top + barHeight + 16), 1],
        ),
      ),
    );
    final contentTop = headerEnd > 0
        ? math.max(top + barHeight, MediaQuery.paddingOf(context).top)
        : top + barHeight;
    return Stack(
      children: [
        Positioned.fill(
          child: Center(
            child: SizedBox(
              width: maxContentWidth,
              child: AcademyPageInsets(
                top: contentTop + academyChromeContentGap,
                bottom: bottom,
                child: child,
              ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          // Cached as their own layers: the content scrolls under them.
          child: RepaintBoundary(
            child: IgnorePointer(
              child: headerBackgroundBuilder?.call(context, edge) ?? edge,
            ),
          ),
        ),
        Positioned(
          top: top,
          left: 0,
          right: headerEnd,
          child: RepaintBoundary(
            child: AcademyChromeBar(
              height: barHeight,
              title: titleWidget == null ? title : null,
              middle: titleWidget,
              subtitle: subtitle,
              trailing: trailing == null
                  ? null
                  : Align(
                      alignment: Alignment.topCenter,
                      widthFactor: 1,
                      child: trailing,
                    ),
              leading: leading,
            ),
          ),
        ),
      ],
    );
  }
}
