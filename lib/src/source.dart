import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'widget_span.dart';

/// A stretch of text in one style.
@immutable
class Run {
  const Run(this.start, this.end, this.style);

  final int start;
  final int end;

  /// Fully resolved, and only what decides where glyphs land.
  final TextStyle style;

  @override
  bool operator ==(Object other) =>
      other is Run &&
      other.start == start &&
      other.end == end &&
      other.style == style;

  @override
  int get hashCode => Object.hash(start, end, style);
}

/// What a span says and how wide it is set, however it is cut into spans.
///
/// Two spans that read and look the same give equal sources: a tappable word,
/// a plain one, and an [EvenEdgeWidgetSpan] standing in for it.
@immutable
class Source {
  Source._({
    required this.text,
    required this.runs,
    required this.widgets,
    required this.glued,
    required this.hasStandIns,
    required this.textScaler,
    required this.locale,
  });

  factory Source.of(
    InlineSpan span, {
    required TextScaler textScaler,
    Locale? locale,
    List<PlaceholderDimensions>? placeholderDimensions,
  }) {
    final text = StringBuffer();
    final runs = <Run>[];
    final widgets = <int, double>{};
    final glued = <TextRange>[];
    var placeholders = 0;
    var hasStandIns = false;

    void add(String s, TextStyle style) {
      if (s.isEmpty) return;
      final start = text.length;
      text.write(s);
      final look = _look(style);
      final last = runs.lastOrNull;
      if (last != null && last.end == start && last.style == look) {
        runs.last = Run(last.start, text.length, look);
      } else {
        runs.add(Run(start, text.length, look));
      }
    }

    void walk(InlineSpan span, TextStyle inherited) {
      final style = inherited.merge(span.style);
      if (span is TextSpan) {
        if (span.text case final s?) add(s, style);
        for (final child in span.children ?? const <InlineSpan>[]) {
          walk(child, style);
        }
      } else if (span is EvenEdgeWidgetSpan) {
        hasStandIns = true;
        final start = text.length;
        walk(span.text, style);
        if (_canBreak.hasMatch(text.toString().substring(start))) {
          glued.add(TextRange(start: start, end: text.length));
        }
      } else if (span is PlaceholderSpan) {
        widgets[text.length] = _widthOf(
          span,
          placeholderDimensions?.elementAtOrNull(placeholders++),
          scaleOf(style, textScaler),
        );
        add('\ufffc', style);
      }
    }

    walk(span, const TextStyle());
    return Source._(
      text: text.toString(),
      runs: runs,
      widgets: widgets,
      glued: glued,
      hasStandIns: hasStandIns,
      textScaler: textScaler,
      locale: locale,
    );
  }

  /// The words as read, stand-ins spelled out, other widgets as U+FFFC.
  final String text;

  final List<Run> runs;

  /// Width of each inline widget that is not a stand-in, by offset.
  final Map<int, double> widgets;

  /// Stand-ins holding a place where a line could end.
  final List<TextRange> glued;

  /// Not part of what makes two sources equal: it changes no line.
  final bool hasStandIns;

  final TextScaler textScaler;
  final Locale? locale;

  bool isGlued(int offset) =>
      glued.any((r) => r.start < offset && offset < r.end);

  /// Whether [next] is this text with more after it.
  bool isStartOf(Source next) {
    if (next.text.length <= text.length ||
        !next.text.startsWith(text) ||
        next.textScaler != textScaler ||
        next.locale != locale ||
        next.runs.length < runs.length) {
      return false;
    }
    for (var i = 0; i < runs.length; i++) {
      if (next.runs[i].start != runs[i].start ||
          next.runs[i].style != runs[i].style) {
        return false;
      }
    }
    return true;
  }

  @override
  bool operator ==(Object other) =>
      other is Source &&
      other.text == text &&
      listEquals(other.runs, runs) &&
      mapEquals(other.widgets, widgets) &&
      listEquals(other.glued, glued) &&
      other.textScaler == textScaler &&
      other.locale == locale;

  @override
  late final int hashCode = Object.hash(
    text,
    Object.hashAll(runs),
    Object.hashAll(widgets.values),
    textScaler,
    locale,
  );
}

final _canBreak = RegExp(r'[\s\-\u2010]');

/// Flutter scales an inline widget as it scales the text around it.
double scaleOf(TextStyle style, TextScaler scaler) {
  final size = style.fontSize ?? kDefaultFontSize;
  return size == 0 ? 1 : scaler.scale(size) / size;
}

double _widthOf(PlaceholderSpan span, PlaceholderDimensions? known, double k) {
  if (known != null) return known.size.width;
  // A spacer says how wide it is, so the first layout can be right.
  if (span case WidgetSpan(child: SizedBox(:final width?))) return width * k;
  return 0;
}

TextStyle _look(TextStyle s) => TextStyle(
  inherit: false,
  fontFamily: s.fontFamily,
  fontFamilyFallback: s.fontFamilyFallback,
  fontSize: s.fontSize,
  fontWeight: s.fontWeight,
  fontStyle: s.fontStyle,
  letterSpacing: s.letterSpacing,
  wordSpacing: s.wordSpacing,
  locale: s.locale,
  fontFeatures: s.fontFeatures,
  fontVariations: s.fontVariations,
);

/// [span] with every stand-in put back to the word it stands for.
InlineSpan asWords(InlineSpan span) {
  if (span is EvenEdgeWidgetSpan) {
    return span.style == null
        ? span.text
        : TextSpan(style: span.style, children: [span.text]);
  }
  final children = span is TextSpan ? span.children : null;
  if (children == null) return span;
  final spelled = [for (final child in children) asWords(child)];
  if (listEquals(spelled, children)) return span;
  return TextSpan(
    text: (span as TextSpan).text,
    style: span.style,
    children: spelled,
  );
}

bool holdsStandIn(InlineSpan span) =>
    // `visitChildren` goes on for as long as it is told true.
    !span.visitChildren((child) => child is! EvenEdgeWidgetSpan);
