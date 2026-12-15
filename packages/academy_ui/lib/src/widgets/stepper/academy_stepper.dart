import '../../foundation/localizations/academy_localizations.dart';

import 'package:cupertino_ui/cupertino_ui.dart';

import '../../theme/academy_theme.dart';
import '../icon/academy_sf_image.dart';
import 'academy_action_stepper.dart';

class AcademyStepper extends StatelessWidget {
  const AcademyStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 10,
    this.wide = false,
    this.label,
  }) : assert(!wide || label == null),
       onDecrease = null,
       onIncrease = null,
       centered = false,
       color = null,
       _actions = false;

  /// Callback-driven variant without a value: each half is enabled when its
  /// callback is non-null. 94 x 32 pill inside a 112 x 44 hit area.
  const AcademyStepper.actions({
    super.key,
    required this.onDecrease,
    required this.onIncrease,
    this.centered = false,
    this.color,
  }) : value = 0,
       min = 0,
       max = 0,
       wide = false,
       label = null,
       onChanged = _ignoreChange,
       _actions = true;

  final int value, min, max;
  final ValueChanged<int> onChanged;
  final VoidCallback? onDecrease, onIncrease;
  final bool centered;

  /// A localized value between two circular buttons. Provide a bounded width for
  /// longer labels. This option is separate from the fixed-size [wide] style.
  final String? label;

  /// A 112 x 44 row accessory with the 94 x 32 pill at its end; the larger
  /// minus target reaches the row's text gap (Yalla, Quran AppStepper).
  final bool wide;

  /// Tint of the actions variant; defaults to the theme's text color.
  final Color? color;
  final bool _actions;

  static void _ignoreChange(int _) {}

  @override
  Widget build(BuildContext context) {
    if (_actions) {
      return AcademyActionStepper(
        onDecrease: onDecrease,
        onIncrease: onIncrease,
        centered: centered,
        color: color ?? AcademyTheme.of(context).colorScheme.onSurface,
      );
    }
    final tint = AcademyTheme.of(context).colorScheme.onSurface;
    if (wide) {
      return AcademyActionStepper(
        color: tint,
        semanticValue: '$value',
        onDecrease: value > min ? () => onChanged(value - 1) : null,
        onIncrease: value < max ? () => onChanged(value + 1) : null,
      );
    }
    final theme = AcademyTheme.of(context);
    Widget glyph(IconData icon, bool enabled) => IgnorePointer(
      child: MediaQuery.withNoTextScaling(
        child: AcademySfIcon(
          icon,
          size: AcademyTheme.of(context).sizes.stepperIcon,
          boxSize: 17,
          color: tint.withValues(alpha: enabled ? 1 : .35),
        ),
      ),
    );
    Widget hit(bool increase) {
      final enabled = increase ? value < max : value > min;
      return SizedBox(
        width: label == null ? 48 : 44,
        height: label == null ? null : 44,
        child: Semantics(
          label: increase
              ? AcademyLocalizations.of(context).increase
              : AcademyLocalizations.of(context).decrease,
          value: label ?? '$value',
          excludeSemantics: true,
          onTap: enabled
              ? () {
                  AcademyTheme.of(context).interaction.selectionClick();
                  onChanged(value + (increase ? 1 : -1));
                }
              : null,
          button: true,
          enabled: enabled,
          child: CupertinoButton(
            padding: EdgeInsets.zero,
            minimumSize: Size.zero,
            onPressed: enabled
                ? () {
                    AcademyTheme.of(context).interaction.selectionClick();
                    onChanged(value + (increase ? 1 : -1));
                  }
                : null,
            child: label == null
                ? const SizedBox.expand()
                : Center(
                    child: Container(
                      height: 24,
                      width: 24,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: tint.withValues(alpha: .10),
                        shape: BoxShape.circle,
                      ),
                      child: glyph(
                        increase ? theme.icons.plus : theme.icons.minus,
                        enabled,
                      ),
                    ),
                  ),
          ),
        ),
      );
    }

    if (label case final text?) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          hit(false),
          Flexible(
            child: ExcludeSemantics(
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyDetail.copyWith(color: tint),
              ),
            ),
          ),
          hit(true),
        ],
      );
    }
    return SizedBox(
      width: 96,
      height: 44,
      child: Stack(
        alignment: AlignmentDirectional.centerStart,
        children: [
          PositionedDirectional(
            start: 0,
            child: Container(
              width: 96,
              height: 32,
              decoration: BoxDecoration(
                color: tint.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(theme.radii.stepper),
              ),
            ),
          ),
          PositionedDirectional(
            start: 47.5,
            child: Container(
              width: 1,
              height: 18,
              color: tint.withValues(alpha: .3),
            ),
          ),
          Positioned.fill(child: Row(children: [hit(false), hit(true)])),
          PositionedDirectional(
            start: 15.5,
            top: 13.5,
            child: glyph(AcademyTheme.of(context).icons.minus, value > min),
          ),
          PositionedDirectional(
            start: 63.5,
            top: 13.5,
            child: glyph(AcademyTheme.of(context).icons.plus, value < max),
          ),
        ],
      ),
    );
  }
}
