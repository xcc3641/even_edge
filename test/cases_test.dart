import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:even_edge/even_edge.dart';
import 'package:even_edge/src/setup.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

// The same list the example shows.
// ignore: avoid_relative_lib_imports
import '../example/lib/cases.dart';

const _style = TextStyle(fontFamily: 'Roboto', fontSize: 18);

/// Phones, most of the way to a tablet in split view.
final _widths = [for (var w = 260.0; w <= 430; w += 10) w, 507.0, 600.0, 694.0];

Setup _setup(Case c, {EvenEdgeOptions options = const EvenEdgeOptions()}) {
  final pinned = Setup.suits(c.direction, c.align);
  return Setup(
    span: c.build(_style.fontSize!),
    style: _style,
    options: pinned ? options : EvenEdgeOptions.off,
    pinned: pinned,
    textScaler: TextScaler.linear(c.scale),
    locale: null,
    maxLines: c.maxLines,
    strutStyle: null,
    textHeightBehavior: null,
    textDirection: c.direction,
    shown: Shown(),
  );
}

EvenEdgeLayout _lay(
  String text,
  double width, {
  EvenEdgeOptions options = const EvenEdgeOptions(),
  EvenEdgeLayout? before,
}) => EvenEdgeLayout.of(
  TextSpan(text: text, style: _style),
  maxWidth: width,
  options: options,
  before: before,
);

List<String> _read(EvenEdgeLayout l) => [
  for (final x in l.lines) l.text.substring(x.start, x.end),
];

/// The lines of [text] at every phone width.
Iterable<List<String>> _swept(String text) => [
  for (var w = 240.0; w <= 430; w += 2) _read(_lay(text, w)),
];

/// Which line every word is on.
List<int> _places(EvenEdgeLayout l) => [
  for (final word in RegExp(r'\S+').allMatches(l.text))
    l.lines.lastIndexWhere((line) => line.start <= word.start),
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
    final font = File(
      '$root/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf',
    );
    await (FontLoader(
      'Roboto',
    )..addFont(font.readAsBytes().then((b) => ByteData.sublistView(b)))).load();
  });

  for (final MapEntry(key: name, value: list) in cases.entries) {
    group(name, () {
      for (final c in list) {
        test(c.name, () {
          final span = TextSpan(
            style: _style,
            children: [c.build(_style.fontSize!)],
          );
          for (final width in c.width == null ? _widths : [c.width!]) {
            final setup = _setup(c);
            final shown = setup.at(width, const []);
            if (c.plain) {
              // The very span that was passed in.
              expect(
                shown == setup.span ||
                    listEquals((shown as TextSpan).children, [setup.span]),
                isTrue,
                reason: '$width',
              );
              continue;
            }
            final layout = EvenEdgeLayout.of(
              span,
              maxWidth: width,
              textScaler: TextScaler.linear(c.scale),
            );
            // Nothing lost, added or moved.
            final text = layout.text;
            expect(layout.span.toPlainText().length, span.toPlainText().length);
            var at = 0;
            for (final l in layout.lines) {
              expect(
                text.substring(at, l.start).trim().replaceAll('\ufffc', ''),
                isEmpty,
              );
              at = l.end;
              // Nothing over the edge, nothing loose or tight.
              expect(l.width, lessThanOrEqualTo(width), reason: '$width $l');
              expect(l.letterSpacing, 0);
              expect(l.wordSpacing, 0);
            }
            expect(text.substring(at).trim(), isEmpty);
          }
        });
      }
    });
  }

  group('where a line may end', () {
    final names = cases['Books']!.singleWhere(
      (c) => c.name == 'Names and titles',
    );
    final numbers = cases['Books']!.singleWhere(
      (c) => c.name == 'Numbers and units',
    );
    String say(Case c) => c.build(18).toPlainText();

    test('not between a title and a name', () {
      for (final lines in _swept(say(names))) {
        for (final line in lines) {
          expect(line, isNot(matches(r'\b(Mrs?|Dr|St)\.$')));
        }
      }
    });

    test('not between a number and its unit', () {
      for (final lines in _swept(say(numbers))) {
        for (final line in lines.skip(1)) {
          expect(line, isNot(matches(r'^(kg|m|cm|p\.m\.)\b')));
        }
      }
    });

    test('after a dash, never before one', () {
      const text =
          'She opened the box—slowly, slowly—and there it was—a very small—no, '
          'a very, very small elephant.';
      var after = 0;
      for (final lines in _swept(text)) {
        for (final line in lines) {
          expect(line, isNot(startsWith('—')));
          if (line.endsWith('—')) after++;
        }
      }
      expect(after, greaterThan(0));
    });

    test('not inside a web address, unless it is wider than the column', () {
      const text =
          'The map is at https://example.org/far-side/north-shore and nobody '
          'has ever folded it back.';
      for (var width = 350.0; width < 430; width += 5) {
        expect(
          _read(_lay(text, width)).join('\n'),
          contains('https://example.org/far-side/north-shore'),
        );
      }
      expect(_lay(text, 200).isEven, isFalse);
    });

    test('between sentences of one word', () {
      final lines = _read(_lay('Splash! ' * 12, 300));
      // As many as fit: every place is as good as the next.
      final counts = [for (final l in lines) l.split(' ').length];
      expect(counts.take(counts.length - 1).toSet(), hasLength(1));
    });

    test('hardly ever leaving one word at the end', () {
      int alone(EvenEdgeOptions options) {
        var n = 0;
        for (final text in paragraphs) {
          for (final width in [288.0, 343.0, 398.0]) {
            final lines = _read(_lay(text, width, options: options));
            if (lines.length > 1 && !lines.last.contains(' ')) n++;
          }
        }
        return n;
      }

      final plain = alone(EvenEdgeOptions.off);
      expect(plain, greaterThan(20));
      expect(alone(const EvenEdgeOptions()), lessThan(plain / 10));
    });
  });

  group('while things move', () {
    for (final (name, options) in const [
      ('', EvenEdgeOptions()),
      (', with spaces drawn in', EvenEdgeOptions(maxWordSpacing: 15)),
    ]) {
      test('text that grows leaves the lines above alone$name', () {
        for (final text in paragraphs.where((p) => p.length > 80).take(12)) {
          EvenEdgeLayout? before;
          var places = <int>[];
          for (var end = 1; end <= text.length; end++) {
            final layout = _lay(
              text.substring(0, end),
              343,
              options: options,
              before: before,
            );
            final now = _places(layout);
            for (final (i, line) in places.indexed) {
              // The last line may hand words on to a new one, never back.
              expect(
                now[i],
                line == places.last ? anyOf(line, line + 1) : line,
              );
            }
            before = layout;
            places = now;
          }
        }
      });
    }

    test('text shown bit by bit in colour does not move at all', () {
      final text = paragraphs.first;
      EvenEdgeLayout at(int shown) => EvenEdgeLayout.of(
        TextSpan(
          style: _style,
          children: [
            TextSpan(text: text.substring(0, shown)),
            TextSpan(
              text: text.substring(shown),
              style: const TextStyle(color: Color(0x00000000)),
            ),
          ],
        ),
        maxWidth: 343,
      );
      final lines = _read(at(text.length));
      for (var i = 0; i < text.length; i += 3) {
        expect(_read(at(i)), lines);
      }
    });

    test('a column being dragged moves few words back', () {
      var frames = 0, back = 0;
      for (final text in paragraphs.where((p) => p.length > 80).take(12)) {
        List<int>? was;
        for (var width = 280.0; width <= 430; width++) {
          final now = _places(_lay(text, width));
          if (was != null) {
            frames++;
            if ([for (final (i, line) in now.indexed) line - was[i]]
                    .reduce(max) >
                0) {
              back++;
            }
          }
          was = now;
        }
      }
      expect(back / frames, lessThan(0.08));
    });
  });
}
