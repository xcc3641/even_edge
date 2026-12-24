import 'package:even_edge/even_edge.dart';
import 'package:material_ui/material_ui.dart';

import 'fonts.dart';
import 'look.dart';
import 'settings.dart';

/// Picks one of a few.
class Choice<T> extends StatelessWidget {
  const Choice({
    super.key,
    required this.value,
    required this.all,
    required this.pick,
  });

  final T value;
  final Map<T, String> all;
  final ValueChanged<T> pick;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return SegmentedButton<T>(
      showSelectedIcon: false,
      style: ButtonStyle(
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 14),
        ),
        minimumSize: const WidgetStatePropertyAll(Size(0, 40)),
        side: WidgetStatePropertyAll(BorderSide(color: look.line)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? look.ink : look.quiet,
        ),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(fontFamily: sans, fontSize: 14, letterSpacing: 0),
        ),
      ),
      segments: [
        for (final e in all.entries)
          ButtonSegment(value: e.key, label: Text(e.value)),
      ],
      selected: {value},
      onSelectionChanged: (v) => pick(v.single),
    );
  }
}

class LevelChoice extends StatelessWidget {
  const LevelChoice(this.settings, {super.key});

  final Settings settings;

  @override
  Widget build(BuildContext context) => Choice(
    value: settings.level,
    all: const {
      EvenEdgeLevel.calm: 'Calm',
      EvenEdgeLevel.natural: 'Natural',
      EvenEdgeLevel.meticulous: 'Meticulous',
    },
    pick: (v) => settings.set(() => settings.level = v),
  );
}

/// What the chosen level does, in a few words.
class LevelNote extends StatelessWidget {
  const LevelNote(this.level, {super.key});

  final EvenEdgeLevel level;

  @override
  Widget build(BuildContext context) => Text(switch (level) {
    EvenEdgeLevel.calm => 'Fewest stranded words, spacing untouched',
    EvenEdgeLevel.natural => 'Straighter edge, spacing adjusted a little',
    EvenEdgeLevel.meticulous => 'Straightest edge, spacing adjusted more',
  }, style: TextStyle(fontSize: 13, color: Look.of(context).quiet));
}

class FontChoice extends StatelessWidget {
  const FontChoice(this.settings, {super.key});

  final Settings settings;

  @override
  Widget build(BuildContext context) => Choice(
    value: settings.font,
    all: const {serif: 'Serif', sans: 'Sans', round: 'Round'},
    pick: (v) => settings.set(() => settings.font = v),
  );
}

/// A name, a slider and the number it stands at.
class Dial extends StatelessWidget {
  const Dial({
    super.key,
    required this.name,
    required this.value,
    required this.min,
    required this.max,
    required this.change,
  });

  /// How wide the column is, where there is [room] for so much.
  Dial.width(Settings settings, double room, {super.key})
    : name = 'Width',
      value = settings.widthIn(room),
      min = room < Settings.minWidth ? room : Settings.minWidth,
      max = room < Settings.maxWidth ? room : Settings.maxWidth,
      change = settings.setWidth;

  Dial.size(Settings settings, {super.key})
    : name = 'Size',
      value = settings.size,
      min = Settings.minSize,
      max = Settings.maxSize,
      change = ((v) => settings.set(() => settings.size = v.roundToDouble()));

  final String name;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> change;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final style = TextStyle(fontSize: 14, color: look.quiet);
    return Row(
      children: [
        ExcludeSemantics(child: Text(name, style: style)),
        const SizedBox(width: 4),
        Expanded(
          child: Semantics(
            label: name,
            child: Slider(value: value, min: min, max: max, onChanged: change),
          ),
        ),
        SizedBox(
          width: 28,
          child: Text(
            '${value.round()}',
            textAlign: TextAlign.end,
            style: style,
          ),
        ),
      ],
    );
  }
}

class PasteButton extends StatelessWidget {
  const PasteButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: look.ink,
        side: BorderSide(color: look.quiet),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        minimumSize: const Size(0, 40),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(
          fontFamily: sans,
          fontSize: 14,
          letterSpacing: 0,
        ),
      ),
      child: const Text('Paste text'),
    );
  }
}

/// Text that does something.
class LinkText extends StatelessWidget {
  const LinkText(this.text, {super.key, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onTap,
    style: TextButton.styleFrom(
      foregroundColor: Look.of(context).ink,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      minimumSize: const Size(0, 40),
      textStyle: const TextStyle(
        fontFamily: sans,
        fontSize: 14,
        letterSpacing: 0,
        decoration: TextDecoration.underline,
      ),
    ),
    child: Text(text),
  );
}

/// A column with a right edge that can be dragged.
class WidthHandle extends StatelessWidget {
  const WidthHandle({
    super.key,
    required this.settings,
    required this.textWidth,
    required this.child,
  });

  /// The room it takes next to the text.
  static const width = 24.0;

  final Settings settings;
  final double textWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return IntrinsicHeight(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(width: textWidth, child: child),
          MouseRegion(
            cursor: SystemMouseCursors.resizeLeftRight,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: (_) => settings.setWidth(textWidth),
              onHorizontalDragUpdate: (d) => settings.widenBy(d.delta.dx),
              child: SizedBox(
                width: width,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    VerticalDivider(width: 1, color: look.line),
                    CustomPaint(
                      size: const Size(width, 32),
                      painter: _Grip(fill: look.ink, arrows: look.page),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// What to take hold of: an arrow each way.
class _Grip extends CustomPainter {
  const _Grip({required this.fill, required this.arrows});

  final Color fill;
  final Color arrows;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(8)),
      Paint()..color = fill,
    );
    final center = size.center(Offset.zero);
    final line = Paint()
      ..color = arrows
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final way in const [-1.0, 1.0]) {
      canvas.drawPath(
        Path()
          ..moveTo(center.dx + way * 3.5, center.dy - 4)
          ..lineTo(center.dx + way * 7.5, center.dy)
          ..lineTo(center.dx + way * 3.5, center.dy + 4),
        line,
      );
    }
  }

  @override
  bool shouldRepaint(_Grip old) => old.fill != fill || old.arrows != arrows;
}
