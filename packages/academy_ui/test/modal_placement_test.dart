import 'package:academy_ui/academy_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/academy_test_host.dart';

Future<BuildContext> _mountHost(WidgetTester tester, Size size) async {
  phone(tester, size: size);
  late BuildContext host;
  await tester.pumpWidget(
    AcademyApp(
      home: Builder(
        builder: (context) {
          host = context;
          return const SizedBox.expand();
        },
      ),
    ),
  );
  return host;
}

void main() {
  testWidgets('center placement adapts and dismisses by dragging', (
    tester,
  ) async {
    final context = await _mountHost(tester, const Size(480, 850));
    final result = showAcademyModal<void>(
      context,
      title: 'Modal title',
      placement: AcademyModalPlacement.center,
      builder: (_) => const SizedBox.expand(),
    );
    await tester.pumpAndSettle();

    final panel = find.byType(AcademyModalScaffold);
    var bounds = tester.getRect(panel);
    expect(bounds.width, 448);
    expect(bounds.center.dx, 240);
    expect(bounds.center.dy, closeTo(425, 10));

    final panelElement = tester.element(panel);
    tester.view.physicalSize = const Size(1200, 850);
    await tester.pumpAndSettle();

    bounds = tester.getRect(panel);
    expect(bounds.width, 520);
    expect(bounds.center.dx, 600);
    expect(tester.element(panel), same(panelElement));

    final header = tester.getCenter(find.text('Modal title'));
    final drag = await tester.startGesture(header);
    await drag.moveBy(const Offset(0, 20));
    await drag.moveBy(const Offset(0, 35));
    await tester.pump(const Duration(milliseconds: 150));
    expect(tester.getRect(panel).top, greaterThan(bounds.top));

    await drag.up();
    await tester.pumpAndSettle();
    expect(tester.getRect(panel).top, closeTo(bounds.top, .5));

    await tester.flingFrom(header, const Offset(0, 340), 1400);
    await tester.pumpAndSettle();
    expect(panel, findsNothing);
    await result;
  });

  testWidgets('the default modal uses a bottom detent', (tester) async {
    final context = await _mountHost(tester, const Size(390, 844));
    showAcademyModal<void>(
      context,
      title: 'Modal title',
      builder: (_) => const SizedBox.expand(),
    );
    await tester.pumpAndSettle();

    final bounds = tester.getRect(find.byType(AcademyModalScaffold));
    expect(bounds.width, 390);
    expect(bounds.top, closeTo(422, .5));
  });
}
