import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:even_edge/even_edge.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _style = TextStyle(fontFamily: 'Roboto', fontSize: 17);

const _natural = EvenEdgeOptions(level: EvenEdgeLevel.natural);

const _harbour =
    'By six the harbour was awake. Ropes creaked, gulls argued over the '
    'morning’s scraps, and the well-known smell of tar and coffee drifted up '
    'to the house on the hill, where Ines was still looking for her other shoe.';

/// The lines a [TextPainter] really draws: what each says and how wide it is.
List<(String, double)> _drawn(
  InlineSpan span,
  double maxWidth, {
  TextScaler textScaler = TextScaler.noScaling,
  double indent = 0,
}) {
  final painter = TextPainter(
    text: span,
    textDirection: TextDirection.ltr,
    textScaler: textScaler,
  );
  var widgets = 0;
  span.visitChildren((s) {
    if (s is PlaceholderSpan) widgets++;
    return true;
  });
  painter
    ..setPlaceholderDimensions([
      for (var i = 0; i < widgets; i++)
        PlaceholderDimensions(
          size: Size(indent, 0),
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          baselineOffset: 0,
        ),
    ])
    ..layout(maxWidth: maxWidth);
  final text = span.toPlainText(includeSemanticsLabels: false);
  final out = <(String, double)>[];
  var at = 0;
  for (final m in painter.computeLineMetrics()) {
    final end = painter.getLineBoundary(TextPosition(offset: at)).end;
    out.add((text.substring(at, end).trimRight(), m.width));
    at = end;
    if (at < text.length && text[at] == '\n') at++;
  }
  painter.dispose();
  return out;
}

List<String> _read(EvenEdgeLayout layout) => [
  for (final l in layout.lines) layout.text.substring(l.start, l.end),
];

/// Every token its own span, as an app with tappable words builds them.
List<InlineSpan> _tokens(
  String text, {
  bool tappable = false,
  Set<int> swapped = const {},
  TextStyle? Function(int i)? styleOf,
}) => [
  for (final (i, m) in RegExp(r"[\w’'-]+|[^\w’'-]").allMatches(text).indexed)
    if (swapped.contains(i))
      EvenEdgeWidgetSpan(
        text: TextSpan(text: m[0], style: styleOf?.call(i)),
        builder: (_, word) => Text.rich(word),
      )
    else
      TextSpan(
        text: m[0],
        style: styleOf?.call(i),
        recognizer: tappable && m[0]!.trim().isNotEmpty
            ? (TapGestureRecognizer()..onTap = () {})
            : null,
      ),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final paragraphs = [
    for (final p
        in (jsonDecode(File('test/fixtures/parity.json').readAsStringSync())
                as Map)['paragraphs']
            as List)
      p['text'] as String,
  ];

  setUpAll(() async {
    final root = Platform.environment['FLUTTER_ROOT']!;
    for (final face in ['Regular', 'Italic']) {
      final font = File(
        '$root/bin/cache/artifacts/material_fonts/Roboto-$face.ttf',
      );
      await (FontLoader('Roboto')
            ..addFont(font.readAsBytes().then((b) => ByteData.sublistView(b))))
          .load();
    }
  });

  group('what is planned is what is drawn', () {
    for (final (level, width) in [
      for (final level in EvenEdgeLevel.values)
        for (final width in [260.0, 343.0, 560.0]) (level, width),
    ]) {
      test('${level.name} at $width', () {
        var even = 0;
        for (final text in paragraphs) {
          final layout = EvenEdgeLayout.of(
            TextSpan(text: text, style: _style),
            maxWidth: width,
            options: EvenEdgeOptions(level: level),
          );
          final drawn = _drawn(layout.span, width);
          expect([for (final (s, _) in drawn) s], _read(layout));
          for (final (i, line) in layout.lines.indexed) {
            if (line.width <= width) {
              expect(line.width, lessThanOrEqualTo(width));
            }
            // A line that ends on a hyphen or dash is drawn with the filler.
            if (!drawn[i].$1.endsWith('-') && !drawn[i].$1.endsWith('—')) {
              expect(line.width, closeTo(drawn[i].$2, 0.01), reason: text);
            }
          }
          if (layout.isEven) even++;
        }
        expect(even, greaterThan(paragraphs.length * 0.9));
      });
    }
  });

  test('the edge is more even than Flutter leaves it', () {
    double spread(EvenEdgeLayout l) {
      final ends = [
        for (final x in l.lines)
          if (!x.endsParagraph) x.width,
      ];
      return ends.length < 2 ? 0 : ends.reduce(max) - ends.reduce(min);
    }

    var before = 0.0, calm = 0.0, natural = 0.0;
    for (final text in paragraphs) {
      final span = TextSpan(text: text, style: _style);
      before += spread(
        EvenEdgeLayout.of(span, maxWidth: 343, options: EvenEdgeOptions.off),
      );
      calm += spread(EvenEdgeLayout.of(span, maxWidth: 343));
      natural += spread(
        EvenEdgeLayout.of(span, maxWidth: 343, options: _natural),
      );
    }
    expect(calm, lessThan(before * 0.85));
    expect(natural, lessThan(before / 2));
  });

  group('with a rag depth', () {
    const deep = EvenEdgeOptions(ragDepth: 0.2);

    ({double bare, int alone}) edge(EvenEdgeOptions options, double width) {
      var bare = 0.0, alone = 0;
      for (final text in paragraphs) {
        final layout = EvenEdgeLayout.of(
          TextSpan(text: text, style: _style),
          maxWidth: width,
          options: options,
        );
        for (final line in layout.lines) {
          if (line.endsParagraph) {
            final said = layout.text.substring(line.start, line.end).trim();
            if (layout.lines.length > 1 && !said.contains(' ')) alone++;
          } else {
            bare += width - line.width;
          }
        }
      }
      return (bare: bare, alone: alone);
    }

    for (final width in [230.0, 260.0, 300.0]) {
      test('the lines end nearer the edge at $width', () {
        final before = edge(const EvenEdgeOptions(), width);
        final after = edge(deep, width);
        expect(after.bare, lessThan(before.bare));
        expect(after.alone, lessThanOrEqualTo(before.alone));
      });

      test('what is planned is what is drawn at $width', () {
        for (final text in paragraphs) {
          final layout = EvenEdgeLayout.of(
            TextSpan(text: text, style: _style),
            maxWidth: width,
            options: deep,
          );
          expect([
            for (final (s, _) in _drawn(layout.span, width)) s,
          ], _read(layout));
        }
      });
    }

    test('no line is emptied to fill the others', () {
      const options = EvenEdgeOptions(ragDepth: 0.2, breakCompounds: false);
      for (final text in [
        '“That pot has no cracks!” Piper exclaimed, her adventurous spirit '
            'returning. “Mochi, clear the runway!”',
        'Suddenly, a loud sound echoed through the air. Chugga-chugga, '
            'chugga-chugga, toot!',
      ]) {
        for (var width = 120.0; width <= 400; width += 4) {
          final layout = EvenEdgeLayout.of(
            TextSpan(text: text, style: _style),
            maxWidth: width,
            options: options,
          );
          for (final line in layout.lines) {
            if (line.endsParagraph) continue;
            expect(
              line.width,
              greaterThan(width * 0.3),
              reason: '$width: ${_read(layout)}',
            );
          }
        }
      }
    });

    test('the line an indent opens is not the one left short', () {
      const options = EvenEdgeOptions(ragDepth: 0.2, breakCompounds: false);
      const text =
          'Loch stood on a wooden chair at the favorite neighborhood sushi '
          'spot in The District. He puffed out his chest with a big smirk.';
      for (final width in <double>[168, 170, 172, 174, 176]) {
        final layout = EvenEdgeLayout.of(
          TextSpan(
            style: _style,
            children: [
              WidgetSpan(child: SizedBox(width: _style.fontSize! * 1.5)),
              const TextSpan(text: text),
            ],
          ),
          maxWidth: width,
          options: options,
        );
        final first = layout.lines.first;
        final next = layout.text.substring(first.end).trimLeft().split(' ')[0];
        final word = TextPainter(
          text: TextSpan(text: ' $next', style: _style),
          textDirection: TextDirection.ltr,
        )..layout();
        expect(
          first.width + word.width,
          greaterThan(width),
          reason: '$width: ${_read(layout)}',
        );
        word.dispose();
      }
    });

    test('is a share of the width', () {
      expect(() => EvenEdgeOptions(ragDepth: 0), throwsAssertionError);
      expect(() => EvenEdgeOptions(ragDepth: 0.6), throwsAssertionError);
      expect(deep, const EvenEdgeOptions(ragDepth: 0.2));
      expect(deep, isNot(const EvenEdgeOptions()));
      expect(deep.hashCode, isNot(const EvenEdgeOptions().hashCode));
    });
  });

  group('with word spaces that may shrink', () {
    const tight = EvenEdgeOptions(maxWordSpacing: 15);

    for (final width in [230.0, 260.0, 300.0]) {
      test('the column is fuller, and drawn as planned, at $width', () {
        final most = 0.15 * _style.fontSize! * 0.25 + 0.1;
        var bare = 0.0, plain = 0.0, drawnIn = 0;
        for (final text in paragraphs) {
          final span = TextSpan(text: text, style: _style);
          final layout = EvenEdgeLayout.of(
            span,
            maxWidth: width,
            options: tight,
          );
          expect([
            for (final (s, _) in _drawn(layout.span, width)) s,
          ], _read(layout));
          for (final line in layout.lines) {
            expect(line.letterSpacing, 0);
            expect(line.wordSpacing, inInclusiveRange(-most, 0));
            expect(line.width, lessThanOrEqualTo(width));
            if (line.wordSpacing < 0) drawnIn++;
            if (!line.endsParagraph) bare += width - line.width;
          }
          for (final line in EvenEdgeLayout.of(span, maxWidth: width).lines) {
            expect(line.wordSpacing, 0);
            if (!line.endsParagraph) plain += width - line.width;
          }
        }
        expect(drawnIn, greaterThan(0));
        expect(bare, lessThan(plain));
      });
    }
  });

  group('with letters that may draw closer', () {
    const tight = EvenEdgeOptions(maxTracking: 10);

    test('is off unless asked for', () {
      expect(const EvenEdgeOptions().maxTracking, 0);
      expect(tight.maxTracking, 10);
      expect(tight, isNot(const EvenEdgeOptions()));
    });

    for (final width in [230.0, 260.0, 300.0]) {
      test('the column is fuller, and drawn as planned, at $width', () {
        final most = 10 / 1000 * _style.fontSize! + 1e-9;
        var bare = 0.0, plain = 0.0, drawnIn = 0;
        for (final text in paragraphs) {
          final span = TextSpan(text: text, style: _style);
          final layout = EvenEdgeLayout.of(
            span,
            maxWidth: width,
            options: tight,
          );
          expect([
            for (final (s, _) in _drawn(layout.span, width)) s,
          ], _read(layout));
          for (final line in layout.lines) {
            expect(line.wordSpacing, 0);
            expect(line.letterSpacing, inInclusiveRange(-most, 0));
            expect(line.width, lessThanOrEqualTo(width));
            if (line.letterSpacing < 0) drawnIn++;
            if (!line.endsParagraph) bare += width - line.width;
          }
          for (final line in EvenEdgeLayout.of(span, maxWidth: width).lines) {
            if (!line.endsParagraph) plain += width - line.width;
          }
        }
        expect(drawnIn, greaterThan(0));
        expect(bare, lessThan(plain));
      });
    }
  });

  test('spacing stays inside the allowance', () {
    const natural = EvenEdgeLevel.natural;
    for (final options in const [
      EvenEdgeOptions(maxTracking: 20, maxWordSpacing: 20),
      _natural,
      EvenEdgeOptions(level: EvenEdgeLevel.meticulous),
      EvenEdgeOptions(level: natural, maxTracking: 6, maxWordSpacing: 0),
      EvenEdgeOptions(level: natural, maxTracking: 0, maxWordSpacing: 15),
    ]) {
      final em = _style.fontSize!, space = em * 0.25;
      for (final text in paragraphs) {
        final layout = EvenEdgeLayout.of(
          TextSpan(text: text, style: _style),
          maxWidth: 300,
          options: options,
        );
        for (final l in layout.lines) {
          expect(
            l.letterSpacing.abs(),
            lessThanOrEqualTo(options.maxTracking / 1000 * em + 1e-9),
          );
          expect(
            l.wordSpacing.abs(),
            lessThanOrEqualTo(options.maxWordSpacing / 100 * space + 0.1),
          );
        }
      }
    }
  });

  group('the text is never changed', () {
    test('any input, any width', () {
      final random = Random(7);
      final bits = [
        'a', 'the', 'harbour', 'well-known', 'in-person', '12', 'Mr.', '—', //
        '“Oh!”',
        'naïve',
        'e\u0301',
        '👩‍👩‍👧',
        '日本語',
        'مرحبا',
        'ไทย',
        '\u00a0',
        '\u200b', '\u00ad', 'x' * 60, 'https://example.org/a/b-c?d=e', //
      ];
      const gaps = [' ', ' ', ' ', '  ', '\n', '\n\n', '\r\n', '\t', '', '-'];
      for (var i = 0; i < 400; i++) {
        final text = [
          if (random.nextInt(6) == 0) gaps[random.nextInt(gaps.length)],
          for (var n = random.nextInt(60); n > 0; n--) ...[
            bits[random.nextInt(bits.length)],
            gaps[random.nextInt(gaps.length)],
          ],
        ].join();
        final span = TextSpan(style: _style, text: text);
        final width = random.nextDouble() * 500;
        final layout = EvenEdgeLayout.of(span, maxWidth: width);
        expect(layout.text, text);
        expect(layout.span.toPlainText(), text);
        // Lines come in order, cover every word, and are what is drawn.
        var at = 0;
        for (final l in layout.lines) {
          expect(text.substring(at, l.start).trim(), isEmpty);
          at = l.end;
        }
        expect(text.substring(at).trim(), isEmpty);
      }
    });

    test('an indent wider than half the column', () {
      for (var width = 60.0; width < 400; width += 11) {
        for (final indent in [0.3, 0.55, 0.8, 0.97, 1.5]) {
          final layout = EvenEdgeLayout.of(
            TextSpan(
              style: _style,
              children: [
                WidgetSpan(child: SizedBox(width: width * indent)),
                const TextSpan(text: _harbour),
              ],
            ),
            maxWidth: width,
          );
          expect(layout.text, '\ufffc$_harbour');
          expect(layout.lines, isNotEmpty);
        }
      }
    });

    test('nor what is read aloud, or tapped', () {
      final tap = TapGestureRecognizer()..onTap = () {};
      final span = TextSpan(
        style: _style,
        children: [
          TextSpan(text: _harbour.substring(0, 60)),
          TextSpan(
            text: _harbour.substring(60, 190),
            recognizer: tap,
            semanticsLabel: 'a long link',
          ),
          TextSpan(text: _harbour.substring(190)),
        ],
      );
      final layout = EvenEdgeLayout.of(span, maxWidth: 260);
      expect(layout.isEven, isTrue);
      expect(
        layout.span.getSemanticsInformation(),
        span.getSemanticsInformation(),
      );
      expect(layout.span.toPlainText(), span.toPlainText());
      for (var i = 60; i < 190; i++) {
        final hit = layout.span.getSpanForPosition(TextPosition(offset: i));
        expect((hit as TextSpan?)?.recognizer, tap, reason: '$i');
      }
    });
  });

  group('left alone', () {
    const span = TextSpan(text: _harbour, style: _style);

    test('when off', () {
      final layout = EvenEdgeLayout.of(
        span,
        maxWidth: 300,
        options: EvenEdgeOptions.off,
      );
      expect(layout.span, same(span));
      expect(layout.isEven, isFalse);
      expect(_read(layout), [for (final (s, _) in _drawn(span, 300)) s]);
    });

    test('without a width, or without room', () {
      for (final width in [double.infinity, 0.0, 1.0]) {
        final layout = EvenEdgeLayout.of(span, maxWidth: width);
        expect(layout.span, same(span), reason: '$width');
      }
    });

    test('one word, no words, or a script this does not handle', () {
      for (final text in ['', ' ', '\n', 'Harbour', '港は六時に目を覚ました。 今日も晴れ。']) {
        final span = TextSpan(text: text, style: _style);
        expect(EvenEdgeLayout.of(span, maxWidth: 80).span, same(span));
      }
    });
  });

  group('one text, one set of lines', () {
    final indent = WidgetSpan(
      alignment: PlaceholderAlignment.baseline,
      baseline: TextBaseline.alphabetic,
      child: SizedBox(width: _style.fontSize! * 1.5),
    );
    // A large first letter, and speech in italics.
    TextStyle? look(int i) => i == 0
        ? const TextStyle(fontSize: 34)
        : i > 40 && i < 60
        ? const TextStyle(fontStyle: FontStyle.italic, letterSpacing: 0.3)
        : null;
    InlineSpan page({bool tappable = false, Set<int> swapped = const {}}) =>
        TextSpan(
          style: _style,
          children: [
            for (final text in [
              _harbour,
              'She found it in the garden.',
              _harbour,
            ]) ...[
              indent,
              ..._tokens(
                text,
                tappable: tappable,
                swapped: swapped,
                styleOf: look,
              ),
              const TextSpan(text: '\n'),
            ],
          ],
        );
    List<String> lines(InlineSpan span, double width) => EvenEdgeLayout.of(
      span,
      maxWidth: width,
    ).lines.map((l) => '$l').toList();

    test('however it is cut into spans', () {
      final whole = TextSpan(text: _harbour, style: _style);
      final cut = TextSpan(style: _style, children: _tokens(_harbour));
      for (var width = 200.0; width < 500; width += 7) {
        expect(lines(cut, width), lines(whole, width));
      }
    });

    test('tapped, coloured, or with any word swapped for a widget', () {
      final plain = page();
      for (final width in [240.0, 300.0, 343.0, 420.0]) {
        final expected = lines(plain, width);
        expect(lines(page(tappable: true), width), expected);
        for (var i = 0; i < 80; i += 2) {
          expect(lines(page(swapped: {i, i + 2}), width), expected);
        }
      }
    });

    test('and a painter draws those lines', () {
      final layout = EvenEdgeLayout.of(page(), maxWidth: 300);
      expect(layout.isEven, isTrue);
      expect(
        [
          for (final (s, _) in _drawn(
            layout.span,
            300,
            indent: _style.fontSize! * 1.5,
          ))
            if (s.isNotEmpty) s,
        ],
        [
          for (final s in _read(layout))
            // The indent is a widget the painter counts as a character.
            if (s.isNotEmpty) s,
        ].indexed.map((e) {
          final line = layout.lines[e.$1];
          final opens =
              line.start > 0 && layout.text[line.start - 1] == '\ufffc';
          return opens ? '\ufffc${e.$2}' : e.$2;
        }).toList(),
      );
    });

    test('paragraphs share an edge at the levels of the original', () {
      final text = [_harbour, paragraphs[2], paragraphs[7]].join('\n');
      final layout = EvenEdgeLayout.of(
        TextSpan(text: text, style: _style),
        maxWidth: 343,
        options: _natural,
      );
      final ends = <double>[];
      var longest = 0.0;
      for (final l in layout.lines) {
        if (!l.endsParagraph) longest = max(longest, l.width);
        if (l.endsParagraph) {
          ends.add(longest);
          longest = 0;
        }
      }
      expect(ends, hasLength(3));
      expect(ends.reduce(max) - ends.reduce(min), lessThan(1));
    });
  });

  test('follows the text size', () {
    const span = TextSpan(text: _harbour, style: _style);
    const scaler = TextScaler.linear(1.6);
    final scaled = EvenEdgeLayout.of(span, maxWidth: 343, textScaler: scaler);
    final large = EvenEdgeLayout.of(
      TextSpan(
        text: _harbour,
        style: _style.copyWith(fontSize: _style.fontSize! * 1.6),
      ),
      maxWidth: 343,
    );
    expect(_read(scaled), _read(large));
    expect([
      for (final (s, _) in _drawn(scaled.span, 343, textScaler: scaler)) s,
    ], _read(scaled));
  });
}
