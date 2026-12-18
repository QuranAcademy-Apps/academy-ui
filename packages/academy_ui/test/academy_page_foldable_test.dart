import 'package:academy_ui/academy_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const content = ValueKey('content');
  const command = ValueKey('command');
  final ios = TargetPlatformVariant.only(TargetPlatform.iOS);

  testWidgets('page commands move without remounting content', (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(466, 678);
    var taps = 0;
    await tester.pumpWidget(
      AcademyApp(
        home: AcademyPage(
          title: 'Page',
          maxContentWidth: double.infinity,
          actions: [
            AcademyChromeButton(
              key: command,
              icon: CupertinoIcons.add,
              label: 'Add',
              onPressed: () => taps++,
            ),
          ],
          child: const SizedBox.expand(key: content),
        ),
      ),
    );
    final body = find.byKey(content);
    final button = find.byKey(command);
    final element = tester.element(body);
    expect(tester.getRect(body).right, 382);
    expect(tester.getRect(button).left, greaterThanOrEqualTo(382));
    await tester.tap(button);

    tester.view.physicalSize = const Size(951, 669);
    await tester.pumpAndSettle();
    expect(tester.element(body), same(element));
    expect(tester.getRect(body).left, 85);
    expect(tester.getRect(body).right, 866);
    expect(tester.getRect(button).right, lessThanOrEqualTo(866));
    expect(tester.getRect(button).top, lessThan(80));
    await tester.tap(button);

    tester.view.physicalSize = const Size(669, 951);
    await tester.pumpAndSettle();
    final bar = tester.getRect(find.byType(AcademyChromeBar));
    expect(bar.top, 24);
    expect(bar.right, 545);

    tester.view.physicalSize = const Size(466, 678);
    await tester.pumpAndSettle();
    expect(tester.element(body), same(element));
    expect(tester.getRect(button).left, greaterThanOrEqualTo(382));
    await tester.tap(button);
    expect(taps, 3);
  }, variant: ios);

  testWidgets('short cover and ordinary phone keep the command inline', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    for (final size in [const Size(466, 678), const Size(402, 874)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(
        AcademyApp(
          home: Center(
            child: SizedBox(
              height: size.width == 466 ? 180 : size.height,
              child: AcademyPage(
                title: 'Page',
                trailing: AcademyChromeButton(
                  key: command,
                  icon: CupertinoIcons.add,
                  label: 'Add',
                  onPressed: () {},
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
      );
      expect(
        find.descendant(
          of: find.byType(AcademyChromeBar),
          matching: find.byKey(command),
        ),
        findsOneWidget,
      );
    }
  }, variant: ios);
}
