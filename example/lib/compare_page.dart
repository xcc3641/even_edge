import 'package:even_edge/even_edge.dart';
import 'package:flutter/material.dart';

import 'passages.dart';
import 'settings.dart';
import 'uneven_lines.dart';

/// The same paragraphs, as Flutter sets them and with an even rag.
class ComparePage extends StatelessWidget {
  const ComparePage(this.settings, {super.key});

  final Settings settings;

  static const _gap = 56.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final both = constraints.maxWidth >= settings.width * 2 + _gap + 64;
      final width = settings.width.clamp(0.0, constraints.maxWidth - 48);
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (both || !settings.even) _Column(settings, width, even: false),
          if (both) const SizedBox(width: _gap - WidthHandle.width),
          if (both || settings.even) _Column(settings, width, even: true),
        ],
      );
    },
  );
}

class _Column extends StatelessWidget {
  const _Column(this.settings, this.width, {required this.even});

  final Settings settings;
  final double width;
  final bool even;

  @override
  Widget build(BuildContext context) {
    final options = even ? settings.options : EvenEdgeOptions.off;
    // The small line between paragraphs is the space between them. Setting
    // them in one text gives them one edge.
    final span = TextSpan(
      style: settings.style,
      children: [
        for (final (i, passage) in passages.indexed) ...[
          if (i > 0)
            TextSpan(
              text: '\n\n',
              style: TextStyle(fontSize: settings.size * 0.6),
            ),
          TextSpan(text: passage),
        ],
      ],
    );
    final layout = EvenEdgeLayout.of(span, maxWidth: width, options: options);
    final uneven = UnevenLines.find(layout, settings.size, width).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            text: even ? 'even_edge' : 'Text',
            children: [
              if (settings.marks)
                TextSpan(
                  text: '   $uneven uneven',
                  style: TextStyle(color: uneven == 0 ? quiet : mark),
                ),
            ],
          ),
          style: const TextStyle(fontSize: 13, color: quiet),
        ),
        const SizedBox(height: 16),
        WidthHandle(
          settings: settings,
          textWidth: width,
          child: CustomPaint(
            painter: settings.marks
                ? UnevenLines(layout, settings.size, width)
                : null,
            child: SelectionArea(
              child: EvenEdgeText.rich(span, options: options),
            ),
          ),
        ),
      ],
    );
  }
}

/// A column with a right edge that can be dragged.
class WidthHandle extends StatelessWidget {
  const WidthHandle({
    super.key,
    required this.settings,
    required this.textWidth,
    required this.child,
  });

  static const width = 28.0;

  final Settings settings;
  final double textWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(width: textWidth, child: child),
        MouseRegion(
          cursor: SystemMouseCursors.resizeLeftRight,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: (_) => settings.width = textWidth,
            onHorizontalDragUpdate: (d) => settings.width += d.delta.dx,
            child: SizedBox(
              width: width,
              child: Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const VerticalDivider(width: 1, color: hairline),
                    Container(
                      width: 5,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xffb4b4ba),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
