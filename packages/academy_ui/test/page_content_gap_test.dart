import 'package:academy_ui/academy_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('page content starts below the fade under the bar', (
    tester,
  ) async {
    late double top;
    await tester.pumpWidget(
      AcademyApp(
        home: AcademyPage(
          title: 'T',
          child: Builder(
            builder: (context) {
              top = AcademyPageInsets.topOf(context);
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    final bar = tester.getBottomLeft(find.text('T')).dy;
    // The fade is 16 long; the first row must not start inside it.
    expect(academyChromeContentGap, greaterThanOrEqualTo(16));
    expect(top, greaterThanOrEqualTo(bar + 16 - academyChromeBarHeight));
  });
}
