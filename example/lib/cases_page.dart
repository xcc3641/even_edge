import 'dart:async';

import 'package:even_edge/even_edge.dart';
import 'package:flutter/material.dart';

import 'cases.dart';
import 'compare_page.dart';
import 'settings.dart';

/// Every kind of text in [cases], as Flutter sets it and with an even edge.
class CasesPage extends StatelessWidget {
  const CasesPage(this.settings, {super.key});

  final Settings settings;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = settings.width.clamp(0.0, constraints.maxWidth - 48);
      final both = constraints.maxWidth >= width * 2 + 48 + 64;
      final writing = settings.group == cases.keys.first;
      return Center(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (writing) _Writing(settings, width),
            for (final c in cases[settings.group] ?? cases.values.first)
              Padding(
                padding: const EdgeInsets.only(bottom: 36),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.name, style: const TextStyle(color: quiet)),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (both || !settings.even)
                          _text(c, width, EvenEdgeOptions.off),
                        if (both) const SizedBox(width: 48 - WidthHandle.width),
                        if (both || settings.even)
                          _text(c, width, settings.options),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
    },
  );

  Widget _text(Case c, double width, EvenEdgeOptions options) => WidthHandle(
    settings: settings,
    textWidth: c.width ?? width,
    child: EvenEdgeText.rich(
      c.build(settings.size),
      style: settings.style.copyWith(height: c.height),
      options: options,
      textAlign: c.align,
      textDirection: c.direction,
      textScaler: TextScaler.linear(c.scale),
      maxLines: c.maxLines,
      overflow: c.maxLines == null ? null : TextOverflow.ellipsis,
    ),
  );
}

/// A text that is written while you watch: the lines above stay put.
class _Writing extends StatefulWidget {
  const _Writing(this.settings, this.width);

  final Settings settings;
  final double width;

  @override
  State<_Writing> createState() => _WritingState();
}

class _WritingState extends State<_Writing> {
  static const _text =
      'Once there was a lamp that was afraid of the dark. It did not tell '
      'anyone, because who would believe a lamp? So every evening it took a '
      'deep breath, and it shone, and it shone, and it kept its eyes on the '
      'moon until morning.';

  int _shown = _text.length;
  Timer? _timer;

  void _start() {
    _timer?.cancel();
    setState(() => _shown = 0);
    _timer = Timer.periodic(const Duration(milliseconds: 35), (timer) {
      setState(() => _shown++);
      if (_shown == _text.length) timer.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 36),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton(
          onPressed: _start,
          style: TextButton.styleFrom(padding: EdgeInsets.zero),
          child: const Text('Written as you watch'),
        ),
        SizedBox(
          width: widget.width,
          height: widget.settings.size * 1.5 * 8,
          child: EvenEdgeText(
            _text.substring(0, _shown),
            style: widget.settings.style,
            options: widget.settings.even
                ? widget.settings.options
                : EvenEdgeOptions.off,
          ),
        ),
      ],
    ),
  );
}
