import 'dart:ui' show DisplayFeature, DisplayFeatureType, DisplayFeatureState;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:academy_ui/academy_ui.dart';

void main() {
  test('only wide Duo mirrors the live right status inset', () {
    const inset = EdgeInsets.fromLTRB(0, 4, 85, 20);
    for (final layout in AcademyFoldableLayout.values) {
      expect(
        layout.balancedPadding(inset),
        layout == AcademyFoldableLayout.wide ? inset.copyWith(left: 85) : inset,
      );
      expect(layout.balancedPadding(EdgeInsets.zero), EdgeInsets.zero);
    }
  });

  const flat = DisplayFeature(
    bounds: Rect.fromLTWH(450, 0, 0, 720),
    type: DisplayFeatureType.fold,
    state: DisplayFeatureState.postureFlat,
  );
  const hinge = DisplayFeature(
    bounds: Rect.fromLTWH(440, 0, 20, 720),
    type: DisplayFeatureType.hinge,
    state: DisplayFeatureState.postureFlat,
  );
  const half = DisplayFeature(
    bounds: Rect.fromLTWH(0, 360, 900, 0),
    type: DisplayFeatureType.fold,
    state: DisplayFeatureState.postureHalfOpened,
  );
  test(
    'ordinary iPhones and tablets do not opt into a foldable layout by width',
    () {
      for (final size in const [
        Size(390, 844),
        Size(844, 390),
        Size(1024, 768),
        Size(900, 669),
        Size(1194, 834),
      ]) {
        for (final platform in TargetPlatform.values) {
          expect(
            AcademyFoldableLayout.resolve(platform, size, const []),
            AcademyFoldableLayout.standard,
          );
        }
      }
      expect(
        AcademyFoldableLayout.resolve(
          TargetPlatform.android,
          const Size(951, 669),
          const [],
        ),
        AcademyFoldableLayout.standard,
      );
      expect(
        AcademyFoldableLayout.resolve(
          TargetPlatform.android,
          const Size(900, 720),
          const [flat],
        ),
        AcademyFoldableLayout.book,
      );
    },
  );
  testWidgets(
    'Duo safe area survives hiding status, preserving keyboard and larger insets',
    (tester) async {
      for (final size in const [
        Size(466, 678),
        Size(951, 669),
        Size(669, 951),
        Size(678, 466),
        Size(871, 669),
      ]) {
        final data = MediaQueryData(
          size: size,
          viewInsets: const EdgeInsets.only(bottom: 300),
        );
        final protected = AcademyFoldableLayout.protectStatus(data);
        expect(protected.viewInsets, data.viewInsets);
        expect(protected.padding.right, switch (size.width) {
          466 => 84,
          951 => 85,
          _ => 0,
        });
        expect(protected.padding, protected.viewPadding);
        expect(
          AcademyFoldableLayout.protectStatus(
            data.copyWith(padding: const EdgeInsets.only(right: 100)),
          ).padding.right,
          100,
        );
      }
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'Android keeps route state across flat, hinge and tabletop transitions',
    (tester) async {
      const size = Size(900, 720);
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      const key = ValueKey('page');
      Element? page;
      for (final feature in [flat, hinge, half, flat]) {
        await tester.pumpWidget(
          AcademyFoldableViewport(
            data: MediaQueryData(size: size, displayFeatures: [feature]),
            child: const SizedBox.expand(key: key),
          ),
        );
        final target = find.byKey(key);
        final element = tester.element(target);
        page ??= element;
        expect(element, same(page));
        final bounds = tester.getRect(target);
        expect(MediaQuery.sizeOf(element), bounds.size);
        expect(
          bounds.size,
          feature == flat
              ? size
              : feature == hinge
              ? const Size(440, 720)
              : const Size(900, 360),
        );
        if (feature == hinge) expect(bounds.overlaps(hinge.bounds), isFalse);
      }
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );
}
