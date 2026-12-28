import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'calm.dart';
import 'fitting.dart';
import 'options.dart';
import 'solver.dart';
import 'source.dart';
import 'words.dart';

/// One line of an [EvenEdgeLayout].
@immutable
class EvenEdgeLine {
  /// Made by [EvenEdgeLayout.of].
  const EvenEdgeLine({
    required this.number,
    required this.start,
    required this.end,
    required this.width,
    required this.endsParagraph,
    this.letterSpacing = 0,
    this.wordSpacing = 0,
  });

  /// Which line of the text this is, blank ones counted: its place in
  /// [TextPainter.computeLineMetrics].
  final int number;

  /// Where the line starts in [EvenEdgeLayout.text].
  final int start;

  /// Where the line ends in [EvenEdgeLayout.text], without the space it ends on.
  final int end;

  /// From the left edge to the end of the last letter, first-line indent
  /// included.
  final double width;

  /// Whether a paragraph ends here. How far such a line reaches says nothing
  /// about the rag.
  final bool endsParagraph;

  /// Pixels added after each letter.
  final double letterSpacing;

  /// Pixels added to each word space, on top of [letterSpacing].
  final double wordSpacing;

  @override
  String toString() =>
      'EvenEdgeLine($start-$end, ${width.toStringAsFixed(1)}px, '
      'letter ${letterSpacing.toStringAsFixed(3)}, '
      'word ${wordSpacing.toStringAsFixed(3)})';
}

/// Where the lines of a text end, and the spacing that gets them there.
///
/// `EvenEdgeText` uses this to lay itself out. Use it directly to get the very
/// same lines elsewhere, in a painter for instance.
class EvenEdgeLayout {
  EvenEdgeLayout._(
    this._original,
    this._source,
    this._maxWidth,
    this._options,
    this._growth,
    this._result,
  );

  /// Lays [text] out to [maxWidth].
  ///
  /// The result depends only on how the text reads and looks: cutting it into
  /// spans differently, adding recognizers, changing colours or swapping words
  /// for `EvenEdgeWidgetSpan`s gives the same lines. Repeated calls are cheap.
  ///
  /// Like [TextPainter], this cannot know the size of inline widgets. A
  /// `SizedBox` of a set width is read by itself; for others pass
  /// [placeholderDimensions], one for each in order, `EvenEdgeWidgetSpan`s left
  /// out.
  ///
  /// For text that is still being written, pass the layout it had [before].
  /// Where the new text carries on from the old, the lines that were full stay
  /// as they are, so nothing already read moves. This works with
  /// [EvenEdgeLevel.calm] only.
  factory EvenEdgeLayout.of(
    InlineSpan text, {
    required double maxWidth,
    EvenEdgeOptions options = const EvenEdgeOptions(),
    TextScaler textScaler = TextScaler.noScaling,
    Locale? locale,
    List<PlaceholderDimensions>? placeholderDimensions,
    EvenEdgeLayout? before,
  }) {
    final source = Source.of(
      text,
      textScaler: textScaler,
      locale: locale,
      placeholderDimensions: placeholderDimensions,
    );
    final growth =
        before != null &&
            options.level == EvenEdgeLevel.calm &&
            before._maxWidth == maxWidth &&
            before._options == options
        ? before._grownInto(source)
        : _Growth.none;
    return EvenEdgeLayout._(
      text,
      source,
      maxWidth,
      options,
      growth,
      _cache.of(source).layout(maxWidth, options, growth),
    );
  }

  _Growth _grownInto(Source next) {
    if (_source == next) return _growth;
    if (!_source.isStartOf(next)) return _Growth.none;
    return _Growth([
      for (final line in lines)
        if (!line.endsParagraph) line.end,
    ], _source.text.length);
  }

  final InlineSpan _original;
  final Source _source;
  final double _maxWidth;
  final EvenEdgeOptions _options;
  final _Growth _growth;
  final _Result _result;

  /// The text as read. Stand-ins are spelled out; any other inline widget is a
  /// U+FFFC.
  String get text => _source.text;

  /// The lines from top to bottom, blank ones left out.
  List<EvenEdgeLine> get lines => _result.lines;

  /// Whether any paragraph was changed. False when the options are off, or
  /// when there was nothing to do or no way to do it.
  bool get isEven => _result.isEven;

  /// The text with the lines built in: laid out to the same width by a
  /// `RichText` or a [TextPainter] it breaks where [lines] says.
  ///
  /// Reads the same as the text passed in. When nothing was changed it is that
  /// very span.
  ///
  /// Text left to Flutter still has its lines pinned if it holds stand-ins: a
  /// line could otherwise end on either side of the widget, where the word has
  /// no break.
  late final InlineSpan span = isEven || _source.hasStandIns
      ? fitSpan(_original, _source, _result.fits, _widthOf)
      : _original;

  double _widthOf(TextSpan word) {
    final painter = TextPainter(
      text: word,
      textDirection: TextDirection.ltr,
      textScaler: _source.textScaler,
      locale: _source.locale,
    )..layout();
    final width = painter.computeLineMetrics().firstOrNull?.width ?? 0;
    painter.dispose();
    return width;
  }

  /// Drops everything measured so far. Happens by itself when fonts load.
  static void clearCache() => _cache.clear();
}

/// What is settled in a text that is being written.
@immutable
class _Growth {
  const _Growth(this.ends, this.from);

  static const none = _Growth([], -1);

  /// Where the lines end that are full.
  final List<int> ends;

  /// How long the text was before. The paragraph this falls in is not done.
  final int from;

  @override
  bool operator ==(Object other) =>
      other is _Growth && other.from == from && listEquals(other.ends, ends);

  @override
  int get hashCode => Object.hash(from, Object.hashAll(ends));
}

class _Result {
  const _Result(this.lines, this.fits, {required this.isEven});

  final List<EvenEdgeLine> lines;

  /// What it takes to break the text there.
  final List<LineFit> fits;
  final bool isEven;
}

final _cache = _Cache();

/// The texts asked for last, measured, with the widths asked for last.
class _Cache {
  static const _texts = 64;

  final _entries = <Source, _MeasuredText>{};
  bool _listening = false;

  _MeasuredText of(Source source) {
    if (!_listening) {
      _listening = true;
      PaintingBinding.instance.systemFonts.addListener(clear);
    }
    final entry = _entries.remove(source) ?? _MeasuredText(source);
    _entries[source] = entry; // The latest asked for is the last to go.
    if (_entries.length > _texts) _entries.remove(_entries.keys.first);
    return entry;
  }

  void clear() => _entries.clear();
}

/// A paragraph of a text, between two newlines.
class _Paragraph {
  _Paragraph(this.start, this.end, this.pieces, this.measured);

  final int start;
  final int end;
  final List<Piece> pieces;

  /// Null when it is left to Flutter.
  final Measured? measured;
}

class _MeasuredText {
  _MeasuredText(this.source);

  final Source source;

  static const _widths = 8;
  final _results = <(double, EvenEdgeOptions, _Growth), _Result>{};
  final _paragraphs = <(bool, bool), List<_Paragraph>>{};

  _Result layout(double maxWidth, EvenEdgeOptions options, _Growth growth) {
    final key = (maxWidth, options, growth);
    final result = _results.remove(key) ?? _compute(maxWidth, options, growth);
    _results[key] = result;
    if (_results.length > _widths) _results.remove(_results.keys.first);
    return result;
  }

  /// Room given up when the lines do not come out as planned.
  static final _marks = RegExp(r'[^\p{L}\p{N}]', unicode: true);

  static const _slack = [1.0, 3.0, 5.0, 7.0, 14.0, 24.0];

  /// The same for lines that are not spaced, which come out as measured.
  static const _calmSlack = [0.05, 1.0, 3.0, 7.0, 14.0, 24.0];

  _Result _compute(double maxWidth, EvenEdgeOptions options, _Growth growth) {
    if (!options.enabled || !maxWidth.isFinite) return _natural(maxWidth);
    final calm = options.level == EvenEdgeLevel.calm;
    final paragraphs = _paragraphs[(options.breakCompounds, calm)] ??= _measure(
      breakCompounds: options.breakCompounds,
      ownRules: calm,
    );
    // Tries used up by each paragraph. One that runs out is left as it was;
    // the others are not held up by it.
    final tries = [
      for (final p in paragraphs) p.measured == null ? _slack.length : 0,
    ];
    final solvers = List<ParagraphSolver?>.filled(paragraphs.length, null);
    final solved = List<List<SolvedLine>?>.filled(paragraphs.length, null);
    final dirty = {for (var i = 0; i < tries.length; i++) i};
    while (true) {
      for (final i in dirty) {
        solvers[i] = solved[i] = null;
        if (tries[i] >= _slack.length) continue;
        final measured = paragraphs[i].measured!;
        final measure = maxWidth - (calm ? _calmSlack : _slack)[tries[i]];
        if (measure > measured.indent && measured.em > 0) {
          if (calm) {
            final p = paragraphs[i];
            solved[i] = solveCalm(
              measured,
              measure,
              held: [
                for (final (i, piece) in p.pieces.indexed)
                  if (growth.ends.contains(piece.end)) i + 1,
              ],
              open: p.start < growth.from && growth.from <= p.end,
              ragDepth: options.ragDepth,
              squeeze: options.maxWordSpacing / 100,
              track: options.maxTracking / 1000,
            );
          } else {
            solvers[i] = ParagraphSolver(measured, measure, options);
          }
        }
        if (solved[i] == null && solvers[i] == null) tries[i] = _slack.length;
      }
      dirty.clear();
      // The original has paragraphs agree on one edge.
      if (solvers.nonNulls.toList() case final live when live.isNotEmpty) {
        final edge = agreedEdge(live);
        for (final (i, solver) in solvers.indexed) {
          solved[i] = solver?.at(edge).lines;
        }
      }
      if (solved.nonNulls.isEmpty) return _natural(maxWidth);
      final set = [
        for (final (i, p) in paragraphs.indexed)
          solved[i] == null ? null : _fit(p, solved[i]!, maxWidth),
      ];
      final result = _settle(paragraphs, set, maxWidth, options, dirty);
      if (result != null) return result;
      for (final i in dirty) {
        tries[i]++;
      }
    }
  }

  List<LineFit> _fit(_Paragraph p, List<SolvedLine> lines, double maxWidth) {
    final fits = <LineFit>[];
    var indent = p.measured!.indent;
    for (final (i, line) in lines.indexed) {
      final last = i == lines.length - 1;
      final target = indent + line.width;
      final hyphen = p.pieces[line.end - 1].bond.insideWord;
      indent = 0;
      fits.add(
        LineFit(
          start: p.pieces[line.start].start,
          end: p.pieces[line.end - 1].end,
          letterSpacing: line.letterSpacing,
          wordSpacing: line.wordSpacing,
          target: target,
          fillAt: last ? -1 : p.pieces[line.end].start - 1,
          // A hyphen has to fit on the line, a space does not.
          fill: last ? 0 : math.max(0, maxWidth - target - (hyphen ? 0.5 : 0)),
        ),
      );
    }
    return fits;
  }

  /// Sets the lines for real, reads their widths back and nudges the tracking
  /// until they land where they were meant to. Null, with the paragraph to
  /// blame in [failed], when the text does not break as planned.
  _Result? _settle(
    List<_Paragraph> paragraphs,
    List<List<LineFit>?> set,
    double maxWidth,
    EvenEdgeOptions options,
    Set<int> failed,
  ) {
    final fits = [for (final lines in set) ...?lines];
    final calm = options.level == EvenEdgeLevel.calm;
    for (var pass = 0; ; pass++) {
      final built = _build(fits, maxWidth);
      final metrics = built.computeLineMetrics();
      final lines = <EvenEdgeLine>[], pins = <LineFit>[];
      var first = 0, moved = false;
      for (final (i, p) in paragraphs.indexed) {
        final own = set[i];
        if (own == null) {
          first = _readLines(built, metrics, p, first, maxWidth, lines, pins);
          continue;
        }
        final limit = options.maxTracking / 1000 * p.measured!.em;
        for (final f in own) {
          if (first >= metrics.length || !_isOnLine(built, f, metrics[first])) {
            built.dispose();
            failed.add(i);
            return null;
          }
          final width = metrics[first].width - (f.fillsHyphen ? f.fill : 0);
          lines.add(
            EvenEdgeLine(
              number: first++,
              start: f.start,
              end: f.end,
              width: width,
              endsParagraph: f.fillAt < 0,
              letterSpacing: f.letterSpacing,
              wordSpacing: f.wordSpacing,
            ),
          );
          pins.add(f);
          final miss = width - f.target;
          // A calm line is set as measured, and lands where it was planned.
          if (calm || pass == 3 || f.fillAt < 0 || miss.abs() < 0.3) continue;
          final letters = letterCount(source.text.substring(f.start, f.end));
          final spacing = (f.letterSpacing - miss / letters)
              .clamp(-limit, limit)
              .toDouble();
          if ((spacing - f.letterSpacing).abs() > 1e-4) {
            f.letterSpacing = spacing;
            moved = true;
          }
        }
      }
      built.dispose();
      if (!moved) return _Result(lines, pins, isEven: true);
    }
  }

  _Result _natural(double maxWidth) {
    final built = _build(const [], maxWidth);
    final metrics = built.computeLineMetrics();
    final lines = <EvenEdgeLine>[], pins = <LineFit>[];
    var first = 0;
    for (final p in _split()) {
      first = _readLines(built, metrics, p, first, maxWidth, lines, pins);
    }
    built.dispose();
    return _Result(lines, pins, isEven: false);
  }

  /// Reads the lines of a paragraph Flutter broke by itself.
  int _readLines(
    ui.Paragraph built,
    List<ui.LineMetrics> metrics,
    _Paragraph p,
    int first,
    double maxWidth,
    List<EvenEdgeLine> lines,
    List<LineFit> pins,
  ) {
    if (p.start == p.end) return first + 1;
    var at = p.start, line = first;
    while (at < p.end) {
      final stop = math.min(_lineEnd(built, at), p.end);
      var end = stop;
      while (end > at && isSpace(source.text.codeUnitAt(end - 1))) {
        end--;
      }
      final width = line < metrics.length ? metrics[line].width : 0.0;
      final last = stop >= p.end;
      final pinned = !last && end < stop && maxWidth.isFinite;
      lines.add(
        EvenEdgeLine(
          number: line,
          start: at,
          end: end,
          width: width,
          endsParagraph: last,
        ),
      );
      pins.add(
        LineFit(
          start: at,
          end: end,
          target: width,
          fillAt: pinned ? stop - 1 : -1,
          fill: pinned ? math.max(0, maxWidth - width) : 0,
        ),
      );
      at = stop;
      line++;
    }
    return line;
  }

  /// Where the line that starts at [start] ends.
  ///
  /// On the web `getLineBoundary` counts the offset a line ends at as part of
  /// it, so the first character of a line gives the line before. The second
  /// gives the right one, unless there is only one.
  static int _lineEnd(ui.Paragraph built, int start) {
    for (final offset in [start + 1, start]) {
      final line = built.getLineBoundary(TextPosition(offset: offset));
      if (line.start == start && line.end > start) return line.end;
    }
    return start + 1;
  }

  /// Whether all of [f] is on the line [metrics] describe.
  ///
  /// `getLineNumberAt` would say, but on the web it miscounts after any
  /// character outside ASCII.
  static bool _isOnLine(ui.Paragraph built, LineFit f, ui.LineMetrics metrics) {
    final boxes = built.getBoxesForRange(f.start, f.end);
    return boxes.isNotEmpty &&
        boxes.every(
          (b) => b.top <= metrics.baseline && b.bottom >= metrics.baseline,
        );
  }

  static final _newline = RegExp('\r\n|[\n\r\v\f\u0085\u2028\u2029]');

  List<_Paragraph> _split() {
    final text = source.text, out = <_Paragraph>[];
    var start = 0;
    for (final m in _newline.allMatches(text)) {
      out.add(_Paragraph(start, m.start, const [], null));
      start = m.end;
    }
    return out..add(_Paragraph(start, text.length, const [], null));
  }

  /// Reads every piece's place off the text set on one line, so that kerning
  /// across the spaces is counted too.
  List<_Paragraph> _measure({
    required bool breakCompounds,
    required bool ownRules,
  }) {
    final built = _build(const [], double.infinity);
    final paragraphs = [
      for (final p in _split())
        _measureParagraph(built, p, breakCompounds, ownRules),
    ];
    built.dispose();
    return paragraphs;
  }

  _Paragraph _measureParagraph(
    ui.Paragraph built,
    _Paragraph p,
    bool breakCompounds,
    bool ownRules,
  ) {
    final text = source.text;
    if (!isSupported(text.substring(p.start, p.end))) return p;
    // An inline widget in front of the first word is an indent.
    var from = p.start;
    while (from < p.end &&
        (text.codeUnitAt(from) == 0xfffc || isSpace(text.codeUnitAt(from)))) {
      from++;
    }
    final pieces = splitWords(
      text,
      from,
      p.end,
      breakCompounds: breakCompounds,
      ownRules: ownRules,
      isGlued: source.glued.isEmpty ? null : source.isGlued,
    );
    if (pieces.length < 2) return p;
    final left = <double>[], right = <double>[];
    for (final x in pieces) {
      var lo = double.infinity, hi = double.negativeInfinity;
      for (final box in built.getBoxesForRange(x.start, x.end)) {
        if (box.direction == TextDirection.rtl) return p;
        lo = math.min(lo, box.left);
        hi = math.max(hi, box.right);
      }
      if (lo > hi) return p;
      left.add(lo);
      right.add(hi);
    }
    final last = pieces.length - 1;
    return _Paragraph(
      p.start,
      p.end,
      pieces,
      Measured(
        widths: [for (var i = 0; i <= last; i++) right[i] - left[i]],
        spaces: [
          for (var i = 0; i <= last; i++)
            i == last || pieces[i].bond.insideWord ? 0 : left[i + 1] - right[i],
        ],
        letters: [
          for (final x in pieces) letterCount(text.substring(x.start, x.end)),
        ],
        bonds: [for (final x in pieces) x.bond],
        words: [
          for (final x in pieces)
            text.substring(x.start, x.end).toLowerCase().replaceAll(_marks, ''),
        ],
        em: _emOf(from, p.end),
        indent: left.first,
      ),
    );
  }

  /// The size most of the text is set in.
  double _emOf(int start, int end) {
    final sizes = <double, int>{};
    for (final run in source.runs) {
      final int length = math.min(run.end, end) - math.max(run.start, start);
      if (length <= 0) continue;
      final size = run.style.fontSize ?? kDefaultFontSize;
      sizes[size] = (sizes[size] ?? 0) + length;
    }
    final most = sizes.entries.reduce((a, b) => b.value > a.value ? b : a).key;
    return source.textScaler.scale(most);
  }

  ui.Paragraph _build(List<LineFit> fits, double maxWidth) {
    final text = source.text;
    final builder = ui.ParagraphBuilder(
      ui.ParagraphStyle(
        textDirection: TextDirection.ltr,
        locale: source.locale,
      ),
    );
    bool spaceAt(int i) => isSpace(text.codeUnitAt(i));
    for (final run in source.runs) {
      final style = run.style;
      builder.pushStyle(style.getTextStyle(textScaler: source.textScaler));
      for (final c in cut(run.start, run.end, fits, spaceAt)) {
        final spaced = c.letter != 0 || c.word != 0;
        if (spaced) {
          builder.pushStyle(
            ui.TextStyle(
              letterSpacing: (style.letterSpacing ?? 0) + c.letter,
              wordSpacing: (style.wordSpacing ?? 0) + c.word,
            ),
          );
        }
        var at = c.start;
        while (at < c.end) {
          final widget = source.widgets[at];
          if (widget != null) {
            builder.addPlaceholder(widget, 1, PlaceholderAlignment.bottom);
            at++;
            continue;
          }
          var stop = c.end;
          if (source.widgets.isNotEmpty) {
            stop = at + 1;
            while (stop < c.end && !source.widgets.containsKey(stop)) {
              stop++;
            }
          }
          builder.addText(text.substring(at, stop));
          at = stop;
        }
        if (spaced) builder.pop();
      }
      builder.pop();
    }
    return builder.build()..layout(ui.ParagraphConstraints(width: maxWidth));
  }
}
