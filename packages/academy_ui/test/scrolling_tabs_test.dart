import 'package:academy_ui/academy_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

const _labels = [
  'Пробуждение',
  'Перед сном',
  'Ночью и во сне',
  'Дурной сон',
  'Беспокойство',
  'Последняя часть ночи',
];

void main() {
  late int index;
  late int? tapped;

  Future<void> pump(WidgetTester tester, {double textScale = 1}) {
    tester.view.physicalSize = const Size(320, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    return tester.pumpWidget(
      AcademyApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: Center(
              child: AcademyScrollingTabs(
                labels: _labels,
                index: index,
                onChanged: (i) => tapped = i,
              ),
            ),
          ),
        ),
      ),
    );
  }

  setUp(() {
    index = 0;
    tapped = null;
  });

  bool onScreen(WidgetTester tester, String label) {
    final rect = tester.getRect(find.text(label));
    return rect.left >= 0 && rect.right <= 320;
  }

  for (final scale in [1.0, 2.0]) {
    testWidgets('no label is cut at ${scale}x', (tester) async {
      await pump(tester, textScale: scale);
      for (final label in _labels) {
        final text = find.text(label, skipOffstage: false);
        expect(
          tester.renderObject<RenderParagraph>(text).didExceedMaxLines,
          isFalse,
          reason: label,
        );
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the selected segment is brought into view', (tester) async {
    await pump(tester);
    await tester.pumpAndSettle();
    expect(onScreen(tester, _labels.last), isFalse);

    index = _labels.length - 1;
    await pump(tester);
    await tester.pumpAndSettle();
    expect(onScreen(tester, _labels.last), isTrue);

    index = 0;
    await pump(tester);
    await tester.pumpAndSettle();
    expect(onScreen(tester, _labels.first), isTrue);
  });

  testWidgets('opens on a selection that is off screen', (tester) async {
    index = 4;
    await pump(tester);
    await tester.pumpAndSettle();
    expect(onScreen(tester, _labels[4]), isTrue);
  });

  testWidgets('reports taps', (tester) async {
    await pump(tester);
    await tester.tap(find.text(_labels[1]));
    expect(tapped, 1);
  });
}
