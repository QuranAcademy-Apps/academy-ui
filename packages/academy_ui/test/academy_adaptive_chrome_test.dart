import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:academy_ui/academy_ui.dart';

void main() {
  testWidgets('fits all five controls or keeps the whole toolbar inline', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(466, 678);
    final actions = List.generate(
      5,
      (i) => SizedBox.square(
        dimension: 44,
        key: ValueKey(i),
        child: Builder(
          builder: (context) =>
              Text(AcademyAdaptiveChrome.isSideGroup(context) ? 'side' : 'row'),
        ),
      ),
    );
    Future<void> resize(double width, double height) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery.fromView(
            view: tester.view,
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                height: height,
                child: AcademyAdaptiveChrome(
                  upper: actions,
                  builder: (_, side) =>
                      side ? const SizedBox.expand() : Row(children: actions),
                ),
              ),
            ),
          ),
        ),
      );
    }

    await resize(466, 415);
    expect(find.text('row'), findsNWidgets(5));
    await resize(466, 416);
    expect(find.text('side'), findsNWidgets(5));
    expect(tester.getRect(find.byKey(const ValueKey(4))).bottom, 416);
    await resize(382, 678);
    expect(find.text('row'), findsNWidgets(5));
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
