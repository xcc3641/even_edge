import 'package:even_edge/even_edge.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// What has to hold on every engine. Run it in a browser too:
///
///     flutter test --platform chrome test/platform_test.dart
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const text =
      'By six the harbour was awake. Ropes creaked, gulls argued over the '
      'morning’s scraps, and the well-known smell of tar and coffee drifted '
      'up to the house on the hill, where Ines was still looking for her '
      'other shoe.';
  const style = TextStyle(fontSize: 10);
  const texts = {
    'one paragraph': text,
    'a newline': '$text\n$text',
    'a blank line': '$text\n\n$text\n\n\n$text',
    'newlines around': '\n$text\n',
    'short lines': 'Yes.\nNo.\n\nWell, a bit of both, and then some of it.',
    'dashes':
        'She opened the box—slowly, slowly—and there it was—a very '
        'small—no, a very, very small elephant.',
    'a word too long': 'A Pneumonoultramicroscopicsilicovolcanoconiosis case.',
  };

  for (final MapEntry(key: name, value: text) in texts.entries) {
    for (final options in const [
      EvenEdgeOptions(),
      EvenEdgeOptions(level: EvenEdgeLevel.natural),
      EvenEdgeOptions.off,
    ]) {
      final how = options.enabled ? options.level.name : 'off';
      test('$name, $how: lines are as drawn', () {
        for (var width = 160.0; width < 420; width += 13) {
          final layout = EvenEdgeLayout.of(
            TextSpan(text: text, style: style),
            maxWidth: width,
            options: options,
          );
          expect(layout.span.toPlainText(), text);
          final painter = TextPainter(
            text: layout.span,
            textDirection: TextDirection.ltr,
          )..layout(maxWidth: width);
          final metrics = painter.computeLineMetrics();
          var at = 0, number = -1;
          for (final line in layout.lines) {
            final reason = '$width $line';
            expect(text.substring(at, line.start).trim(), isEmpty);
            expect(line.number, greaterThan(number), reason: reason);
            at = line.end;
            number = line.number;
            final box = painter
                .getBoxesForSelection(
                  TextSelection(
                    baseOffset: line.start,
                    extentOffset: line.start + 1,
                  ),
                )
                .single;
            final metric = metrics[line.number];
            expect(box.left, closeTo(0, 0.5), reason: reason);
            expect(
              metric.baseline,
              inInclusiveRange(box.top, box.bottom),
              reason: reason,
            );
            // A line that ends on a hyphen or dash is drawn with the filler.
            if (!RegExp('[-—]\$')
                .hasMatch(text.substring(line.start, line.end))) {
              expect(line.width, closeTo(metric.width, 0.01), reason: reason);
            }
          }
          expect(text.substring(at).trim(), isEmpty);
          painter.dispose();
        }
      });
    }
  }

  test('every paragraph is made even, blank lines between or not', () {
    for (final text in [texts['a newline']!, texts['a blank line']!]) {
      for (final width in [240.0, 300.0, 380.0]) {
        final lines = EvenEdgeLayout.of(
          TextSpan(text: text, style: style),
          maxWidth: width,
          options: const EvenEdgeOptions(level: EvenEdgeLevel.natural),
        ).lines;
        final ends = [
          for (final l in lines)
            if (!l.endsParagraph) l.width,
        ]..sort();
        expect(ends.last - ends.first, lessThan(width * 0.12));
      }
    }
  });
}
