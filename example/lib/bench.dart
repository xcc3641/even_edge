import 'dart:ui';

import 'package:even_edge/even_edge.dart';
import 'package:flutter/material.dart';

import 'passages.dart';
import 'settings.dart';

/// Times one 200-word paragraph, then drags its column and counts frames.
/// Open with `?page=bench`, or `?page=bench&level=meticulous`.
class BenchApp extends StatefulWidget {
  const BenchApp({super.key, required this.level});

  final EvenEdgeLevel level;

  @override
  State<BenchApp> createState() => _BenchAppState();
}

class _BenchAppState extends State<BenchApp>
    with SingleTickerProviderStateMixin {
  static final _text = passages.join(' ').split(' ').take(200).join(' ');
  static const _style = TextStyle(
    fontFamily: serif,
    fontSize: 18,
    height: 1.5,
    letterSpacing: 0,
    color: ink,
  );

  late final _drag = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );
  final _frames = <FrameTiming>[];
  final _gaps = <int>[];
  late final _report = <String>['level: ${widget.level.name}'];
  Duration? _last;
  bool _even = false;
  late final _options = EvenEdgeOptions(level: widget.level);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addTimingsCallback(_frames.addAll);
    _drag.addListener(() {
      final now = _drag.lastElapsedDuration!;
      if (_last case final last?) _gaps.add((now - last).inMicroseconds);
      _last = now;
      setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeTimingsCallback(_frames.addAll);
    _drag.dispose();
    super.dispose();
  }

  static String _stat(List<int> micros) {
    micros.sort();
    String at(double q) =>
        (micros[(micros.length * q).floor().clamp(0, micros.length - 1)] / 1000)
            .toStringAsFixed(2);
    return 'median ${at(0.5)} ms, 95% ${at(0.95)} ms, worst ${at(1)} ms';
  }

  void _time(String name, void Function(double width) work, double from) {
    final micros = <int>[];
    // The browser's clock is coarse, so ten widths are timed together.
    for (var i = -40; i < 160; i++) {
      final watch = Stopwatch()..start();
      for (var j = 0; j < 10; j++) {
        work(from + (i + 40) * 0.7 + j * 0.05);
      }
      if (i >= 0) micros.add(watch.elapsedMicroseconds ~/ 10);
    }
    _report.add('$name: ${_stat(micros)}');
  }

  Future<void> _run() async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final span = TextSpan(text: _text, style: _style);
    void draw(InlineSpan span, double width) => (TextPainter(
      text: span,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: width)).dispose();
    for (final (name, from) in [('phone', 280.0), ('tablet', 560.0)]) {
      _time('Text, $name', (w) => draw(span, w), from);
      _time(
        'even_edge lines, $name',
        (w) => EvenEdgeLayout.of(span, maxWidth: w, options: _options),
        from,
      );
      _time(
        'even_edge lines and drawing, $name',
        (w) => draw(
          EvenEdgeLayout.of(span, maxWidth: w, options: _options).span,
          w,
        ),
        from,
      );
    }
    _time('even_edge, first time a text is seen', (w) {
      EvenEdgeLayout.clearCache();
      EvenEdgeLayout.of(span, maxWidth: w, options: _options);
    }, 343);
    for (final even in [false, true]) {
      _even = even;
      await _drag.forward(from: 0);
      _frames.clear();
      _gaps.clear();
      _last = null;
      await _drag.forward(from: 0);
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      final name = even ? 'even_edge' : 'Text';
      _report
        ..add(
          'drag, $name: ${_gaps.length} frames in 4 s, between frames '
          '${_stat(_gaps)}',
        )
        ..add(
          'drag, $name, build and layout: '
          '${_stat([for (final f in _frames) f.buildDuration.inMicroseconds])}',
        );
    }
    setState(() => _report.add('done'));
    for (final line in _report) {
      // The page is also run without a window, where this is all there is.
      // ignore: avoid_print
      print('BENCH $line');
    }
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final line in _report) Text(line),
            const SizedBox(height: 24),
            SizedBox(
              width: 280 + 440 * Curves.easeInOut.transform(_drag.value),
              child: EvenEdgeText(
                _text,
                style: _style,
                options: _even ? _options : EvenEdgeOptions.off,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
