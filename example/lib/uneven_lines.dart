import 'dart:math' as math;

import 'package:even_edge/even_edge.dart';
import 'package:flutter/material.dart';

import 'settings.dart';

/// Marks the lines that spoil the edge: one that stops well short of the others
/// in its paragraph, and a last line of a single word.
class UnevenLines extends CustomPainter {
  UnevenLines(this.layout, this.fontSize, this.width);

  final EvenEdgeLayout layout;
  final double fontSize;
  final double width;

  /// Good Rag's own measure of a poor rag: 8% of the column, or two letters'
  /// height where the column is wide.
  static List<EvenEdgeLine> find(EvenEdgeLayout layout, double size, double w) {
    final limit = math.min(w * 0.08, size * 2);
    final longest = _longest(layout);
    return [
      for (final (i, l) in layout.lines.indexed)
        if (l.endsParagraph
            ? i > 0 &&
                  !layout.lines[i - 1].endsParagraph &&
                  !layout.text.substring(l.start, l.end).contains(' ')
            : longest[i] - l.width > limit)
          l,
    ];
  }

  /// For every line, how long the longest in its paragraph is.
  static List<double> _longest(EvenEdgeLayout layout) {
    final out = <double>[];
    var from = 0;
    for (final (i, l) in layout.lines.indexed) {
      if (!l.endsParagraph) continue;
      final own = layout.lines.sublist(from, i + 1);
      final longest = own
          .where((l) => !l.endsParagraph)
          .fold(0.0, (w, l) => math.max(w, l.width));
      out.addAll([for (final _ in own) longest]);
      from = i + 1;
    }
    return out;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final painter = TextPainter(
      text: layout.span,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: size.width);
    final metrics = painter.computeLineMetrics();
    final longest = _longest(layout);
    final paint = Paint()..color = mark.withValues(alpha: 0.16);
    for (final line in find(layout, fontSize, width)) {
      final baseline = metrics[line.number].baseline;
      final end = line.endsParagraph
          ? line.width
          : longest[layout.lines.indexOf(line)];
      final start = line.endsParagraph ? 0.0 : line.width;
      final rect = Rect.fromLTRB(
        start + (line.endsParagraph ? -3 : 5),
        baseline - fontSize * 0.86,
        end + 3,
        baseline + fontSize * 0.3,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(3)),
        paint,
      );
    }
    painter.dispose();
  }

  @override
  bool shouldRepaint(UnevenLines old) =>
      old.layout != layout || old.fontSize != fontSize || old.width != width;
}
