import 'package:academy_ui/academy_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'folding keeps the selected tab mounted and reserves side space',
    (tester) async {
      final view = tester.view;
      addTearDown(view.reset);
      view.devicePixelRatio = 1;
      view.physicalSize = const Size(466, 678);
      final changes = <int>[];
      await tester.pumpWidget(
        AcademyApp(
          home: AcademyTabScaffold(
            onTabChanged: changes.add,
            tabs: [
              for (var i = 0; i < 3; i++)
                AcademyTab(
                  key: ValueKey(i),
                  label: 'Tab $i',
                  icon: AcademySymbols.bookFill,
                  builder: (_) => Text('Page $i'),
                ),
            ],
          ),
        ),
      );
      expect(find.byType(AcademyFloatingTabBar), findsNothing);
      await tester.tap(find.byKey(const ValueKey(1)));
      await tester.pumpAndSettle();
      final selected = tester.element(find.text('Page 1'));
      expect(AcademyTabSideSpace.of(selected), greaterThan(0));
      for (final size in const [Size(951, 669), Size(466, 678)]) {
        view.physicalSize = size;
        await tester.pumpAndSettle();
        expect(tester.element(find.text('Page 1')), same(selected));
        expect(AcademyTabSideSpace.of(selected) > 0, size.width == 466);
        expect(
          find.byType(AcademyFloatingTabBar),
          size.width == 466 ? findsNothing : findsOneWidget,
        );
      }
      expect(changes, [1]);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );
}
