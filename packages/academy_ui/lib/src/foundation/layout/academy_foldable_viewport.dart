import 'dart:ui' show DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'academy_foldable_layout.dart';

/// Keep the same navigator subtree when a physical hinge appears or moves.
/// A flat, continuous Android display keeps both halves available to pages.
class AcademyFoldableViewport extends StatelessWidget {
  const AcademyFoldableViewport({
    super.key,
    required this.data,
    required this.child,
  });

  final MediaQueryData data;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return MediaQuery(
        data: AcademyFoldableLayout.protectStatus(data),
        child: child,
      );
    }
    final window = Offset.zero & data.size;
    final dividers = data.displayFeatures.where(
      (feature) =>
          feature.type == DisplayFeatureType.hinge ||
          (feature.type == DisplayFeatureType.fold &&
              (feature.state == DisplayFeatureState.postureHalfOpened ||
                  feature.bounds.shortestSide > 0)),
    );
    final panels = DisplayFeatureSubScreen.subScreensInBounds(
      window,
      dividers.map((feature) => feature.bounds),
    );
    final panel = panels.reduce(
      (a, b) => a.width * a.height >= b.width * b.height ? a : b,
    );
    final media = panel == window
        ? data
        : data.removeDisplayFeatures(panel).copyWith(size: panel.size);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        panel.left,
        panel.top,
        window.right - panel.right,
        window.bottom - panel.bottom,
      ),
      child: MediaQuery(data: media, child: child),
    );
  }
}
