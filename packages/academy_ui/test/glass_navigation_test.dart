import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:academy_ui/academy_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/rendering.dart'
    show BackdropFilterLayer, RenderParagraph, RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';

// Navigation design ported from Yalla: tinted glass chrome, neutral tab
// highlight with a saturated symbol, text-only tabs and the modal header with
// close on the leading side.

const _yallaChrome = AcademyChromeColors(
  buttonForeground: Color(0xFF0B131D),
  selection: Color(0xFFE6E7E8),
  selectedIcon: Color(0xFF0B73FE),
  selectedLabel: Color(0xFF0A5FD1),
  unselectedForeground: Color(0xFF0B131D),
  border: Color(0x1F000000),
  shadow: Color(0x12000000),
);

Widget _app(
  Widget child, {
  AcademyChromeStyle style = AcademyChromeStyle.glass,
  AcademyChromeColors colors = _yallaChrome,
  double textScale = 1,
  double width = 390,
}) => AcademyApp(
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: AcademyChromeTheme(
        style: style,
        colors: colors,
        child: Center(
          child: SizedBox(width: width, child: child),
        ),
      ),
    ),
  ),
);

List<AcademyTab> _tabs([List<String>? labels]) => [
  for (final label in labels ?? ['Туры', 'Умра', 'Профиль'])
    AcademyTab(
      key: ValueKey('tab-$label'),
      label: label,
      icon: AcademySymbols.book,
      builder: (_) => const SizedBox(),
    ),
];

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('glass chrome paints the tinted material in $brightness', (
      tester,
    ) async {
      await tester.pumpWidget(
        AcademyApp(
          appearance: AcademyAppearanceController(
            initial: AcademyAppearance(
              mode: brightness == Brightness.dark
                  ? AcademyAppearanceMode.dark
                  : AcademyAppearanceMode.light,
              chromeStyle: AcademyChromeStyle.glass,
            ),
          ),
          home: const Center(
            child: AcademyChromeButton(
              icon: AcademySymbols.back,
              label: 'Назад',
              onPressed: _noop,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AcademyGlassMaterial), findsOneWidget);
      final filter = tester.widget<BackdropFilter>(find.byType(BackdropFilter));
      expect(filter.enabled, isTrue);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('glass fill tracks the theme density without enabling blur', (
    tester,
  ) async {
    const chrome = Center(
      child: AcademyChrome(child: SizedBox.square(dimension: 44)),
    );
    for (final density in [.94, 1.0, .8]) {
      await tester.pumpWidget(
        AcademyApp(
          home: AcademyChromeTheme(
            style: .glass,
            blurSigma: 0,
            glassDensity: density,
            child: chrome,
          ),
        ),
      );

      expect(find.byType(BackdropFilter), findsNothing);
      final fill = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byType(AcademyGlassMaterial),
          matching: find.byType(DecoratedBox),
        ),
      );
      final gradient = (fill.decoration as BoxDecoration).gradient!;
      expect(gradient.colors.map((color) => color.a), everyElement(density));
    }

    final theme = tester.widget<AcademyChromeTheme>(
      find.ancestor(
        of: find.byType(AcademyChrome),
        matching: find.byWidgetPredicate(
          (widget) => widget is AcademyChromeTheme && widget.blurSigma == 0,
        ),
      ),
    );
    final wrapped = theme.wrap(
      tester.element(find.byType(AcademyChrome)),
      chrome,
    );
    expect((wrapped as AcademyChromeTheme).glassDensity, .8);
  });

  testWidgets('an opaque glass fill skips blur and retains the rim cache', (
    tester,
  ) async {
    await tester.pumpWidget(
      const AcademyApp(
        home: AcademyChromeTheme(
          style: .glass,
          glassDensity: 1,
          child: Center(
            child: AcademyChrome(child: SizedBox.square(dimension: 44)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(BackdropFilter), findsNothing);
    expect(tester.layers.whereType<BackdropFilterLayer>(), isEmpty);
    expect(find.byType(SnapshotWidget), findsOneWidget);
  });

  testWidgets('mobile opaque glass retains the original decoration', (
    tester,
  ) async {
    const artworkKey = ValueKey('glass-artwork');
    final previousPlatform = debugDefaultTargetPlatformOverride;
    addTearDown(tester.view.resetDevicePixelRatio);

    Future<Uint8List> capture(
      TargetPlatform platform,
      Brightness brightness,
      double pixelRatio,
    ) async {
      debugDefaultTargetPlatformOverride = platform;
      tester.view.devicePixelRatio = pixelRatio;
      await tester.pumpWidget(
        AcademyApp(
          appearance: AcademyAppearanceController(
            initial: AcademyAppearance(
              mode: brightness == Brightness.dark ? .dark : .light,
            ),
          ),
          home: Center(
            child: RepaintBoundary(
              key: artworkKey,
              child: ColoredBox(
                color: brightness == Brightness.dark
                    ? const Color(0xFF20262F)
                    : const Color(0xFFE9E6DF),
                child: const Padding(
                  padding: EdgeInsets.all(16),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AcademyGlassMaterial(
                        density: 1,
                        child: SizedBox.square(dimension: 44),
                      ),
                      SizedBox(width: 16),
                      AcademyGlassMaterial(
                        density: 1,
                        child: SizedBox(width: 118, height: 44),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(artworkKey),
      );
      final pixels = await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: pixelRatio);
        final data = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        image.dispose();
        return data.buffer.asUint8List();
      });
      return pixels!;
    }

    try {
      for (final brightness in Brightness.values) {
        for (final ratio in [2.0, 3.0]) {
          final reference = await capture(
            TargetPlatform.macOS,
            brightness,
            ratio,
          );
          for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
            final mobile = await capture(platform, brightness, ratio);
            expect(mobile.length, reference.length);
            var maxDelta = 0;
            for (var index = 0; index < mobile.length; index++) {
              final delta = (mobile[index] - reference[index]).abs();
              if (delta > maxDelta) maxDelta = delta;
            }
            expect(
              maxDelta,
              lessThanOrEqualTo(4),
              reason: '$platform $brightness @${ratio}x',
            );
          }
        }
      }
    } finally {
      debugDefaultTargetPlatformOverride = previousPlatform;
    }
  });

  testWidgets('glass reuses its rim raster and skips intermediate sizes', (
    tester,
  ) async {
    final images = <ui.Image>[];
    final onCreate = ui.Image.onCreate;
    ui.Image.onCreate = (image) {
      onCreate?.call(image);
      images.add(image);
    };
    addTearDown(() => ui.Image.onCreate = onCreate);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);

    Future<void> pumpGlass(
      double width, {
      double x = 0,
      Color? rim,
      double radius = 22,
    }) => tester.pumpWidget(
      _app(
        Center(
          child: Transform.translate(
            offset: Offset(x, 0),
            child: AcademyChrome(
              radius: radius,
              child: SizedBox(width: width, height: 44),
            ),
          ),
        ),
        colors: AcademyChromeColors(glassRim: rim),
      ),
    );

    await pumpGlass(44);
    expect(images, isEmpty);
    await tester.pump();
    expect(images.map((image) => image.width), [44]);

    await pumpGlass(44, x: 16);
    await pumpGlass(44, x: 32);
    expect(images, hasLength(1));
    expect(images.first.debugDisposed, isFalse);

    await pumpGlass(65);
    await pumpGlass(95);
    await pumpGlass(120);
    expect(images, hasLength(1));
    expect(images.first.debugDisposed, isTrue);
    await tester.pump();
    expect(images.map((image) => image.width), [44, 120]);

    await pumpGlass(120, rim: const Color(0xFFFFDA85));
    expect(images.last.debugDisposed, isTrue);
    await tester.pump();
    await pumpGlass(120, rim: const Color(0xFFFFDA85), radius: 16);
    expect(images.last.debugDisposed, isTrue);
    await tester.pump();
    expect(images.map((image) => image.width), [44, 120, 120, 120]);

    tester.view.devicePixelRatio = 2;
    await tester.pump();
    expect(images.map((image) => image.width), [44, 120, 120, 120, 240]);
    await tester.pumpWidget(const SizedBox());
    expect(images.every((image) => image.debugDisposed), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bare glass material paints without MediaQuery', (tester) async {
    await tester.pumpWidget(
      RawView(
        view: tester.view,
        child: AcademyTheme(
          data: academyTheme(Brightness.light),
          child: const Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: AcademyGlassMaterial(
                blurSigma: 0,
                child: SizedBox.square(dimension: 44),
              ),
            ),
          ),
        ),
      ),
      wrapWithView: false,
    );
    expect(find.byType(SnapshotWidget), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('high contrast replaces glass with the opaque surface', (
    tester,
  ) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(highContrast: true),
        child: _app(
          const AcademyChromeButton(
            icon: AcademySymbols.back,
            label: 'Назад',
            onPressed: _noop,
          ),
        ),
      ),
    );
    expect(find.byType(AcademyGlassMaterial), findsNothing);
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('chrome colors drive buttons and the selected disc', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AcademyChromeButton(
              key: ValueKey('plain'),
              icon: AcademySymbols.back,
              label: 'Назад',
              onPressed: _noop,
            ),
            AcademyChromeButton(
              key: ValueKey('selected'),
              icon: AcademySymbols.close,
              label: 'Карта',
              selected: true,
              onPressed: _noop,
            ),
          ],
        ),
      ),
    );
    AcademySfImage image(String key) => tester.widget<AcademySfImage>(
      find.descendant(
        of: find.byKey(ValueKey(key)),
        matching: find.byType(AcademySfImage),
      ),
    );
    expect(image('plain').foreground, _yallaChrome.buttonForeground);
    expect(image('selected').foreground, _yallaChrome.selectedIcon);
    final disc = tester
        .widgetList<DecoratedBox>(
          find.descendant(
            of: find.byKey(const ValueKey('selected')),
            matching: find.byType(DecoratedBox),
          ),
        )
        .map((box) => box.decoration)
        .whereType<BoxDecoration>()
        .firstWhere((box) => box.shape == BoxShape.circle);
    expect(disc.color, _yallaChrome.selection);
    expect(
      tester.getSemantics(find.byKey(const ValueKey('selected'))),
      isSemantics(isSelected: true),
    );
  });

  testWidgets('theme chrome colors apply without a chrome theme override', (
    tester,
  ) async {
    await tester.pumpWidget(
      AcademyTheme(
        data: academyTheme(Brightness.light, chromeColors: _yallaChrome),
        child: const Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: AcademyChromeButton(
              icon: AcademySymbols.back,
              label: 'Назад',
              onPressed: _noop,
            ),
          ),
        ),
      ),
    );
    expect(
      tester.widget<AcademySfImage>(find.byType(AcademySfImage)).foreground,
      _yallaChrome.buttonForeground,
    );
  });

  testWidgets('tab bar uses the neutral highlight and keyed buttons', (
    tester,
  ) async {
    var selected = 0;
    await tester.pumpWidget(
      _app(
        AcademyFloatingTabBar(
          tabs: _tabs(),
          index: 1,
          onChanged: (index) => selected = index,
        ),
      ),
    );
    final highlight = tester
        .widgetList<DecoratedBox>(find.byType(DecoratedBox))
        .map((box) => box.decoration)
        .whereType<BoxDecoration>()
        .where((box) => box.color == _yallaChrome.selection);
    expect(highlight, hasLength(1));
    final labels = {
      for (final label in ['Туры', 'Умра', 'Профиль'])
        label: tester.widget<Text>(find.text(label)).style!.color,
    };
    expect(labels['Умра'], _yallaChrome.selectedLabel);
    expect(labels['Туры'], _yallaChrome.unselectedForeground);
    await tester.tap(find.byKey(const ValueKey('tab-Профиль')));
    expect(selected, 2);
  });

  testWidgets('text-only tabs are a 44pt control with bold labels', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        AcademyFloatingTabBar(
          tabs: _tabs(['Мекка', 'Медина']),
          index: 0,
          showIcons: false,
          onChanged: (_) {},
        ),
      ),
    );
    expect(tester.getSize(find.byType(AcademyChrome)).height, 44);
    expect(find.byType(AcademySfIcon), findsNothing);
    final label = tester.widget<Text>(find.text('Мекка')).style!;
    expect(label.fontSize, 14);
    expect(label.fontWeight, FontWeight.w600);
  });

  testWidgets('scrollable text tabs keep the panel bounded', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(
        AcademyFloatingTabBar(
          tabs: _tabs(['Один', 'Два', 'Три', 'Четыре', 'Пять', 'Шесть']),
          index: 0,
          showIcons: false,
          contentWidth: 640,
          scrollController: controller,
          onChanged: (_) {},
        ),
        width: 320,
      ),
    );
    expect(tester.getSize(find.byType(AcademyChrome)).width, 320);
    expect(controller.position.maxScrollExtent, greaterThan(0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('large text tab labels shrink to fit instead of truncating', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        AcademyFloatingTabBar(
          tabs: _tabs(['Туры', 'Умра', 'Чат', 'Профиль']),
          index: 0,
          onChanged: (_) {},
        ),
        textScale: 2,
      ),
    );
    // The test font draws every glyph one em wide: «Профиль» fits at 1×
    // in a quarter of the 390pt bar, but not at 2×.
    final label = tester.widget<Text>(find.text('Профиль'));
    final scale = label.textScaler!.scale(11) / 11;
    expect(scale, greaterThanOrEqualTo(1));
    expect(scale, lessThan(2));
    final rendered = tester.renderObject<RenderParagraph>(find.text('Профиль'));
    expect(rendered.didExceedMaxLines, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('modal header puts close leading and keeps a trailing action', (
    tester,
  ) async {
    var closed = 0, reset = 0;
    await tester.pumpWidget(
      _app(
        AcademyChromeModalHeader(
          title: 'Фильтры',
          closeOnLeading: true,
          onClose: () => closed++,
          trailing: AcademyTextButton(
            label: 'Сбросить',
            onPressed: () => reset++,
          ),
        ),
        width: 600,
      ),
    );
    final close = find.bySemanticsLabel('Закрыть');
    expect(close, findsOneWidget);
    expect(
      tester.getCenter(close).dx,
      lessThan(tester.getCenter(find.text('Фильтры')).dx),
    );
    expect(
      tester.getCenter(find.text('Фильтры')).dy,
      tester.getCenter(find.text('Сбросить')).dy,
    );
    await tester.tap(close);
    await tester.tap(find.text('Сбросить'));
    expect((closed, reset), (1, 1));
  });

  testWidgets('a wide trailing action moves to its own row at large text', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        AcademyChromeModalHeader(
          title: 'Фильтры',
          closeOnLeading: true,
          trailing: AcademyTextButton(label: 'Сбросить', onPressed: () {}),
        ),
        textScale: 2,
        width: 320,
      ),
    );
    expect(
      tester.getTopLeft(find.text('Сбросить')).dy,
      greaterThan(tester.getBottomLeft(find.text('Фильтры')).dy),
    );
    expect(tester.takeException(), isNull);
  });
}

void _noop() {}
