import 'package:even_edge/even_edge.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'compare_page.dart';
import 'passages.dart';
import 'settings.dart';

/// Everything a page of a story asks of its text at once: every word can be
/// tapped, tapped words become widgets, the first letter is large, speech is
/// in italics, paragraphs are indented, and there is a rule under every line.
class StoryPage extends StatefulWidget {
  const StoryPage(this.settings, {super.key});

  final Settings settings;

  @override
  State<StoryPage> createState() => _StoryPageState();
}

class _StoryPageState extends State<StoryPage> {
  static final _token = RegExp(r"[\w’-]+|[^\w’-]");

  /// Offsets of the highlighted words.
  final _lit = <int>{16};
  final _recognizers = <TapGestureRecognizer>[];

  Settings get settings => widget.settings;

  @override
  void dispose() {
    _clear();
    super.dispose();
  }

  void _clear() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  void _toggle(int word) =>
      setState(() => _lit.contains(word) ? _lit.remove(word) : _lit.add(word));

  /// The page, either to be read and tapped or only to be measured.
  TextSpan _span({required bool live}) {
    final speech = settings.style.copyWith(
      fontStyle: FontStyle.italic,
      color: const Color(0xff4a4a8a),
    );
    final children = <InlineSpan>[];
    var offset = 0;
    for (final (i, paragraph) in story.indexed) {
      if (i > 0) children.add(const TextSpan(text: '\n'));
      children.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: SizedBox(width: settings.size * 1.5),
        ),
      );
      var speaking = false;
      for (final m in _token.allMatches(paragraph)) {
        final token = m[0]!, at = offset++;
        if (token == '“') speaking = true;
        final style = speaking ? speech : null;
        if (token == '”') speaking = false;
        final isWord = RegExp(r'\w').hasMatch(token);
        if (live && _lit.contains(at) && isWord) {
          children.add(
            EvenEdgeWidgetSpan(
              text: _word(token, style, first: at == 0),
              builder: (_, word) => GestureDetector(
                onTap: () => _toggle(at),
                child: _Highlight(child: Text.rich(word)),
              ),
            ),
          );
          continue;
        }
        TapGestureRecognizer? tap;
        if (live && isWord) {
          _recognizers.add(
            tap = TapGestureRecognizer()..onTap = () => _toggle(at),
          );
        }
        children.add(_word(token, style, first: at == 0, tap: tap));
      }
    }
    return TextSpan(style: settings.style, children: children);
  }

  TextSpan _word(
    String token,
    TextStyle? style, {
    required bool first,
    TapGestureRecognizer? tap,
  }) => !first
      ? TextSpan(text: token, style: style, recognizer: tap)
      : TextSpan(
          children: [
            TextSpan(
              text: token.substring(0, 1),
              style: TextStyle(fontSize: settings.size * 2, height: 1),
              recognizer: tap,
            ),
            TextSpan(text: token.substring(1), recognizer: tap),
          ],
        );

  @override
  Widget build(BuildContext context) {
    _clear();
    // Hyphenated words can be tapped too, and a widget cannot be split.
    final options = settings.even
        ? EvenEdgeOptions(
            level: settings.level,
            maxTracking: settings.tracking,
            maxWordSpacing: settings.wordSpacing,
            breakCompounds: false,
          )
        : EvenEdgeOptions.off;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = settings.width.clamp(0.0, constraints.maxWidth - 48);
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            WidthHandle(
              settings: settings,
              textWidth: width,
              child: CustomPaint(
                painter: _Rules(
                  _span(live: false),
                  options,
                  settings.size * 1.5,
                ),
                child: EvenEdgeText.rich(_span(live: true), options: options),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Highlight extends StatelessWidget {
  const _Highlight({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned(
        left: -3,
        right: -3,
        top: 2,
        bottom: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xffffd84d),
            borderRadius: BorderRadius.circular(5),
          ),
        ),
      ),
      child,
    ],
  );
}

/// Draws a rule under every line, measuring the text a second time.
///
/// It never sees the highlighted words, only plain text, and still lands under
/// the right lines: the same text gives the same lines.
class _Rules extends CustomPainter {
  _Rules(this.span, this.options, this.indent);

  final TextSpan span;
  final EvenEdgeOptions options;
  final double indent;

  @override
  void paint(Canvas canvas, Size size) {
    final layout = EvenEdgeLayout.of(
      span,
      maxWidth: size.width,
      options: options,
    );
    final painter =
        TextPainter(text: layout.span, textDirection: TextDirection.ltr)
          ..setPlaceholderDimensions([
            for (final _ in story)
              PlaceholderDimensions(
                size: Size(indent, 0),
                alignment: PlaceholderAlignment.baseline,
                baseline: TextBaseline.alphabetic,
                baselineOffset: 0,
              ),
          ])
          ..layout(maxWidth: size.width);
    final paint = Paint()
      ..color = const Color(0xffbcd7ee)
      ..strokeWidth = 1;
    for (final line in painter.computeLineMetrics()) {
      final y = line.baseline + 5;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
    painter.dispose();
  }

  @override
  bool shouldRepaint(_Rules old) =>
      old.span != span || old.options != options || old.indent != indent;
}
