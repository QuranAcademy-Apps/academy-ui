import 'package:cupertino_ui/cupertino_ui.dart';

import '../../../theme/academy_theme.dart';
import '../../icon/academy_sf_image.dart';
import 'academy_chrome.dart';
import 'academy_tabs.dart';

/// A floating 44pt strip of text segments, one per part of the content. Labels
/// keep their natural width; the strip scrolls sideways when they do not fit
/// and brings the selected one into view whenever [index] changes.
class AcademyScrollingTabs extends StatefulWidget {
  const AcademyScrollingTabs({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
  }) : assert(labels.length > 0),
       assert(index >= 0 && index < labels.length);

  final List<String> labels;
  final int index;

  /// Also called for the already selected segment.
  final ValueChanged<int> onChanged;

  @override
  State<AcademyScrollingTabs> createState() => _AcademyScrollingTabsState();
}

class _AcademyScrollingTabsState extends State<AcademyScrollingTabs> {
  final _scroll = ScrollController();
  final _keys = <GlobalKey>[];

  @override
  void initState() {
    super.initState();
    _reveal(animate: false);
  }

  @override
  void didUpdateWidget(AcademyScrollingTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) _reveal(animate: true);
  }

  void _reveal({required bool animate}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final box = _keys[widget.index].currentContext?.findRenderObject();
      if (box == null) return;
      // The strip's own position only: a surrounding list must not move.
      _scroll.position.ensureVisible(
        box,
        alignment: .5,
        duration: animate && !MediaQuery.disableAnimationsOf(context)
            ? AcademyTokens.layoutMotion
            : Duration.zero,
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    while (_keys.length < widget.labels.length) {
      _keys.add(GlobalKey());
    }
    // The strip keeps its height, so the text stops growing where it would not
    // fit.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 2,
      child: Builder(
        builder: (context) => AcademyFloatingTabBar(
          tabs: [
            for (final (i, label) in widget.labels.indexed)
              AcademyTab(
                key: _keys[i],
                label: label,
                // Never drawn by the text-only variant.
                icon: AcademySymbols.book,
                builder: (_) => const SizedBox.shrink(),
              ),
          ],
          index: widget.index,
          onChanged: widget.onChanged,
          density: AcademyTabBarDensity.compact,
          showIcons: false,
          contentWidth: AcademyFloatingTabBar.textContentWidth(
            context,
            widget.labels,
          ),
          scrollController: _scroll,
        ),
      ),
    );
  }
}
