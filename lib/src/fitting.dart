import 'dart:ui' as ui show Locale;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'source.dart';
import 'widget_span.dart';

/// One line of a [Source] with the spacing it is to be set with.
///
/// Flutter has no way to say "end the line here" short of adding a newline,
/// which would change the text. Instead the last space of the line is widened
/// until nothing else fits: trailing space hangs off the line, so nothing
/// shows, and the text stays as it was. After a hyphen there is no space, so
/// the hyphen itself takes the room.
class LineFit {
  LineFit({
    required this.start,
    required this.end,
    this.letterSpacing = 0,
    this.wordSpacing = 0,
    this.fillAt = -1,
    this.fill = 0,
    this.target = 0,
  });

  /// Offsets of the line's words, without the space after them.
  final int start;
  final int end;

  double letterSpacing;
  double wordSpacing;

  /// The character that is widened to end the line, or -1.
  final int fillAt;
  final double fill;

  /// Where the line is meant to end, from the left edge.
  final double target;

  /// Whether the filler is the line's own hyphen.
  bool get fillsHyphen => fillAt >= start && fillAt < end;
}

/// A stretch of text to set with its own spacing.
typedef Cut = ({int start, int end, double letter, double word});

/// Cuts `[start, end)` wherever [fits] change the spacing.
///
/// [spaceAt] tells whether the character at an offset is a space.
List<Cut> cut(
  int start,
  int end,
  List<LineFit> fits,
  bool Function(int offset) spaceAt,
) {
  final cuts = <Cut>[];
  void add(int a, int b, double letter, double word) {
    if (a >= b) return;
    final last = cuts.lastOrNull;
    if (last != null && last.letter == letter && last.word == word) {
      cuts.last = (start: last.start, end: b, letter: letter, word: word);
    } else {
      cuts.add((start: a, end: b, letter: letter, word: word));
    }
  }

  // Word spacing only takes hold in front of a word in the same span, so the
  // space at the end of one is widened as a letter instead.
  void addWords(int a, int b, double letter, double word) {
    if (a < b && word != 0 && spaceAt(b - 1)) {
      add(a, b - 1, letter, word);
      add(b - 1, b, letter + word, 0);
    } else {
      add(a, b, letter, word);
    }
  }

  // Binary search for the first line that reaches past [start].
  var lo = 0, hi = fits.length;
  while (lo < hi) {
    final mid = (lo + hi) >> 1;
    final f = fits[mid];
    if (f.end <= start && f.fillAt < start) {
      lo = mid + 1;
    } else {
      hi = mid;
    }
  }
  var at = start;
  for (; lo < fits.length && at < end; lo++) {
    final f = fits[lo];
    if (f.start >= end) break;
    if (f.start > at) {
      add(at, f.start, 0, 0);
      at = f.start;
    }
    final stop = f.end < end ? f.end : end;
    if (f.fillsHyphen && f.fillAt < end) {
      addWords(at, f.fillAt, f.letterSpacing, f.wordSpacing);
      if (f.fillAt >= at) {
        add(f.fillAt, f.fillAt + 1, f.letterSpacing + f.fill, 0);
        at = f.fillAt + 1;
      }
    }
    if (stop > at) {
      addWords(at, stop, f.letterSpacing, f.wordSpacing);
      at = stop;
    }
    if (f.fillAt >= at && f.fillAt < end) {
      add(at, f.fillAt, 0, 0);
      add(f.fillAt, f.fillAt + 1, f.fill, 0);
      at = f.fillAt + 1;
    }
  }
  add(at, end, 0, 0);
  return cuts;
}

bool isSpace(int codeUnit) =>
    codeUnit == 0x20 ||
    (codeUnit >= 0x09 && codeUnit <= 0x0d) ||
    codeUnit == 0x1680 ||
    (codeUnit >= 0x2000 && codeUnit <= 0x200a && codeUnit != 0x2007) ||
    codeUnit == 0x205f;

/// Rebuilds [span] with [fits] applied. Same text, same recognizers, same
/// widgets in the same order.
InlineSpan fitSpan(
  InlineSpan span,
  Source source,
  List<LineFit> fits,
  double Function(TextSpan word) widthOf,
) {
  var offset = 0;
  bool spaceAt(int i) => isSpace(source.text.codeUnitAt(i));

  InlineSpan walk(InlineSpan span, TextStyle inherited) {
    final style = inherited.merge(span.style);
    if (span is EvenEdgeWidgetSpan) {
      final word = walk(span.text, style);
      final scale = scaleOf(style, source.textScaler);
      final fitted = TextSpan(style: style, children: [word]);
      return WidgetSpan(
        alignment: span.alignment,
        baseline: span.baseline,
        style: span.style,
        child: FixedAdvance(
          width: widthOf(fitted) / scale,
          child: StandIn(
            text: scale == 1 ? fitted : _unscale(fitted, scale),
            builder: span.builder,
          ),
        ),
      );
    }
    if (span is! TextSpan) {
      if (span is PlaceholderSpan) offset++;
      return span;
    }

    var changed = false;
    final pieces = <InlineSpan>[];
    if (span.text case final text? when text.isNotEmpty) {
      final start = offset;
      offset += text.length;
      final cuts = cut(start, offset, fits, spaceAt);
      if (cuts.length > 1 || cuts.first.letter != 0 || cuts.first.word != 0) {
        changed = true;
        for (final c in cuts) {
          pieces.add(
            TextSpan(
              text: text.substring(c.start - start, c.end - start),
              style: c.letter == 0 && c.word == 0
                  ? null
                  : TextStyle(
                      letterSpacing: (style.letterSpacing ?? 0) + c.letter,
                      wordSpacing: (style.wordSpacing ?? 0) + c.word,
                    ),
              recognizer: span.recognizer,
              mouseCursor: span.mouseCursor,
              onEnter: span.onEnter,
              onExit: span.onExit,
            ),
          );
        }
      }
    }
    final children = [
      for (final child in span.children ?? const <InlineSpan>[])
        walk(child, style),
    ];
    if (!changed) {
      if (listEquals(children, span.children ?? const [])) return span;
      return TextSpan(
        text: span.text,
        children: children,
        style: span.style,
        recognizer: span.recognizer,
        mouseCursor: span.mouseCursor,
        onEnter: span.onEnter,
        onExit: span.onExit,
        semanticsLabel: span.semanticsLabel,
        semanticsIdentifier: span.semanticsIdentifier,
        locale: span.locale,
        spellOut: span.spellOut,
      );
    }
    return FittedTextSpan(span, pieces, children);
  }

  return walk(span, const TextStyle());
}

/// An inline widget is laid out at the text's own size and then scaled as a
/// whole. Spacing is in pixels and is not scaled in running text, so it is
/// scaled back here for the word to look the same.
TextSpan _unscale(TextSpan span, double scale) {
  final style = span.style, letter = style?.letterSpacing;
  final word = style?.wordSpacing;
  return TextSpan(
    text: span.text,
    recognizer: span.recognizer,
    style: letter == null && word == null
        ? style
        : style!.copyWith(
            letterSpacing: letter == null ? null : letter / scale,
            wordSpacing: word == null ? null : word / scale,
          ),
    children: [
      for (final child in span.children ?? const <InlineSpan>[])
        child is TextSpan ? _unscale(child, scale) : child,
    ],
  );
}

/// A [TextSpan] whose text is cut into pieces to be spaced, but which still
/// reads, and is announced, as the one span it was.
class FittedTextSpan extends TextSpan {
  FittedTextSpan(
    this.original,
    List<InlineSpan> pieces,
    List<InlineSpan> children,
  ) : _pieces = pieces.length,
      super(
        style: original.style,
        children: [...pieces, ...children],
        locale: original.locale,
        spellOut: original.spellOut,
      );

  final TextSpan original;
  final int _pieces;

  Iterable<InlineSpan> get _rest => children!.skip(_pieces);

  @override
  void computeToPlainText(
    StringBuffer buffer, {
    bool includeSemanticsLabels = true,
    bool includePlaceholders = true,
  }) {
    final label = original.semanticsLabel;
    buffer.write(
      label != null && includeSemanticsLabels ? label : original.text,
    );
    for (final child in _rest) {
      child.computeToPlainText(
        buffer,
        includeSemanticsLabels: includeSemanticsLabels,
        includePlaceholders: includePlaceholders,
      );
    }
  }

  @override
  void computeSemanticsInformation(
    List<InlineSpanSemanticsInformation> collector, {
    ui.Locale? inheritedLocale,
    bool inheritedSpellOut = false,
  }) {
    TextSpan(
      text: original.text,
      recognizer: original.recognizer,
      semanticsLabel: original.semanticsLabel,
      semanticsIdentifier: original.semanticsIdentifier,
      locale: locale,
      spellOut: spellOut,
    ).computeSemanticsInformation(
      collector,
      inheritedLocale: inheritedLocale,
      inheritedSpellOut: inheritedSpellOut,
    );
    for (final child in _rest) {
      if (child is TextSpan) {
        child.computeSemanticsInformation(
          collector,
          inheritedLocale: locale ?? inheritedLocale,
          inheritedSpellOut: spellOut ?? inheritedSpellOut,
        );
      } else {
        child.computeSemanticsInformation(collector);
      }
    }
  }

  @override
  RenderComparison compareTo(InlineSpan other) {
    final result = super.compareTo(other);
    return result == RenderComparison.identical &&
            other is FittedTextSpan &&
            !_sameLabels(other)
        ? RenderComparison.metadata
        : result;
  }

  bool _sameLabels(FittedTextSpan other) =>
      other.original.semanticsLabel == original.semanticsLabel &&
      other.original.semanticsIdentifier == original.semanticsIdentifier;

  @override
  bool operator ==(Object other) =>
      super == other && other is FittedTextSpan && _sameLabels(other);

  @override
  int get hashCode => Object.hash(
    super.hashCode,
    original.semanticsLabel,
    original.semanticsIdentifier,
  );
}
