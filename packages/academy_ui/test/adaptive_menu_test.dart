import 'package:academy_ui/academy_ui.dart'
    show AcademyLazyMenu, AcademyMenuAnchor;
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const folded = Size(466, 678);
  const unfolded = Size(951, 669);
  final ios = TargetPlatformVariant.only(TargetPlatform.iOS);

  for (final external in [false, true]) {
    testWidgets('menu follows folds (external controller: $external)', (
      tester,
    ) async {
      addTearDown(tester.view.reset);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = folded;
      final events = <bool>[];
      final controller = external ? MenuController() : null;
      await tester.pumpWidget(
        CupertinoApp(
          home: Center(
            child: AcademyMenuAnchor(
              controller: controller,
              onVisibilityChanged: events.add,
              menuChildren: const [Text('entry')],
              builder: (_, menu, _) => CupertinoButton(
                onPressed: () => (controller ?? menu).open(),
                child: const Text('trigger'),
              ),
            ),
          ),
        ),
      );
      for (final size in [folded, unfolded, folded]) {
        tester.view.physicalSize = size;
        await tester.pump();
        expect(find.text('entry'), findsNothing);
        if (controller != null) expect(controller.isOpen, isFalse);
        await tester.tap(find.text('trigger'));
        await tester.pumpAndSettle();
        expect(find.text('entry'), findsOneWidget);
      }
      await tester.pumpWidget(const SizedBox.shrink());
      expect(events, [true, false, true, false, true, false]);
    }, variant: ios);
  }

  testWidgets('fold cancels pending and visible lazy menus', (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = folded;
    await tester.pumpWidget(
      CupertinoApp(
        home: Center(
          child: AcademyLazyMenu(
            items: (_) => const [Text('entry')],
            builder: (_, toggle, _) => CupertinoButton(
              onPressed: toggle,
              child: const Text('trigger'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('trigger'));
    for (final size in [unfolded, folded]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      expect(find.text('entry'), findsNothing);
      await tester.tap(find.text('trigger'));
      await tester.pumpAndSettle();
      expect(find.text('entry'), findsOneWidget);
    }
  }, variant: ios);
}
