import 'academy_chrome.dart' show AcademyChrome;

import 'package:flutter/widgets.dart';

import '../../../foundation/layout/academy_foldable_layout.dart';

/// Keep content mounted while the window changes. The builder omits inline
/// actions only when their groups fit in the system column.
class AcademyAdaptiveChrome extends StatelessWidget {
  const AcademyAdaptiveChrome({
    super.key,
    required this.builder,
    this.upper = const [],
    this.lower = const [],
    this.bottom = 0,
    this.spacing = 8,
    this.allowSide = true,
  });

  final Widget Function(BuildContext context, bool side) builder;
  final List<Widget> upper;
  final List<Widget> lower;
  final double bottom;
  final double spacing;

  final bool allowSide;

  double _height(List<Widget> actions) {
    var height = 0.0;
    for (final action in actions) {
      if (height > 0) height += spacing;
      height += action is AcademyChromeSlot ? action.sideExtent : 44;
    }
    return height;
  }

  double get _requiredHeight {
    final above = _height(upper);
    final below = _height(lower);
    final gap = above > 0 && below > 0 ? spacing : 0;
    return AcademyFoldableLayout.sideTop + above + gap + below + bottom;
  }

  static bool isSideGroup(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SideGroup>() != null;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final side =
          allowSide &&
          AcademyFoldableLayout.of(context) == AcademyFoldableLayout.cover &&
          constraints.maxWidth >= MediaQuery.sizeOf(context).width &&
          constraints.maxHeight >= _requiredHeight;
      return Stack(
        fit: StackFit.passthrough,
        children: [
          builder(context, side),
          if (side && upper.isNotEmpty)
            _group(upper, top: AcademyFoldableLayout.sideTop),
          if (side && lower.isNotEmpty) _group(lower, bottom: bottom),
        ],
      );
    },
  );

  Widget _group(List<Widget> actions, {double? top, double? bottom}) =>
      Positioned(
        top: top,
        bottom: bottom,
        right: AcademyFoldableLayout.sideEnd,
        width: AcademyFoldableLayout.coverStrip,
        child: _SideGroup(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: spacing,
            children: actions,
          ),
        ),
      );
}

class _SideGroup extends InheritedWidget {
  const _SideGroup({required super.child});

  @override
  bool updateShouldNotify(_SideGroup oldWidget) => false;
}

/// A custom control declares its vertical footprint next to its content.
/// Plain actions need no metadata. Group direction follows the actual slot.
class AcademyChromeSlot extends StatelessWidget {
  const AcademyChromeSlot({
    super.key,
    required this.sideExtent,
    required this.child,
  });

  factory AcademyChromeSlot.group({
    Key? key,
    required double extent,
    required List<Widget> actions,
  }) => AcademyChromeSlot(
    key: key,
    sideExtent: extent * actions.length,
    child: AcademyChrome(
      radius: extent / 2,
      child: Builder(
        builder: (context) => Flex(
          direction: AcademyAdaptiveChrome.isSideGroup(context)
              ? Axis.vertical
              : Axis.horizontal,
          mainAxisSize: MainAxisSize.min,
          children: actions,
        ),
      ),
    ),
  );

  final double sideExtent;
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}
