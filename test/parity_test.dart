import 'dart:convert';
import 'dart:io';

import 'package:even_edge/src/options.dart';
import 'package:even_edge/src/solver.dart';
import 'package:even_edge/src/words.dart';
import 'package:flutter_test/flutter_test.dart';

/// Holds the port to what the original decided on the same word widths.
/// Regenerate the fixture with tool/parity/export.mjs.
void main() {
  final fixture = jsonDecode(
    File('test/fixtures/parity.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final paragraphs = (fixture['paragraphs'] as List)
      .cast<Map<String, dynamic>>();

  List<double> doubles(Object? list) => [
    for (final v in list as List)
      v == null ? double.infinity : (v as num).toDouble(),
  ];

  test('covers at least 40 paragraphs at 3 measures', () {
    expect(paragraphs.length, greaterThanOrEqualTo(40));
    for (final p in paragraphs) {
      final measures = {for (final c in p['cases'] as List) c['measure']};
      expect(measures, hasLength(3));
    }
  });

  var cases = 0;
  for (final (i, p) in paragraphs.indexed) {
    final text = p['text'] as String;
    test('paragraph $i: ${text.substring(0, text.length.clamp(0, 40))}', () {
      final pieces = splitWords(text, 0, text.length, breakCompounds: true);
      expect([
        for (final x in pieces) text.substring(x.start, x.end),
      ], p['pieces']);
      final widths = doubles(p['widths']);
      final space = (p['space'] as num).toDouble();
      final em = (p['em'] as num).toDouble();

      for (final c in (p['cases'] as List).cast<Map<String, dynamic>>()) {
        cases++;
        final measured = Measured(
          widths: widths,
          spaces: [
            for (final (i, x) in pieces.indexed)
              i + 1 < pieces.length && !x.bond.insideWord ? space : 0,
          ],
          letters: [
            for (final x in pieces) letterCount(text.substring(x.start, x.end)),
          ],
          bonds: [for (final x in pieces) x.bond],
          em: em,
          indent: (c['indent'] as num?)?.toDouble() ?? 0,
        );
        final options = EvenEdgeOptions(
          level: EvenEdgeLevel.values.byName(c['level'] as String),
          maxTracking: (c['track'] as num?)?.toDouble(),
          maxWordSpacing: (c['space'] as num?)?.toDouble(),
        );
        // The original keeps 1px in hand on its first try.
        final solved = ParagraphSolver(
          measured,
          (c['measure'] as num) - 1.0,
          options,
        );
        // The best edge is asked for first, while most is still skipped.
        final lines = solved.at(c['pick'] as int? ?? solved.best).lines;
        final why = '$c';
        expect([for (final l in lines) l.end], c['ends'], reason: why);
        if (c['pick'] == null) expect(solved.best, c['edge'], reason: why);
        for (final (got, want) in [
          (
            [for (var e = 0; e < edgeCount; e++) solved.at(e).columnCost],
            doubles(c['costs']),
          ),
          ([for (final l in lines) l.letterSpacing], doubles(c['ls'])),
          ([for (final l in lines) l.wordSpacing], doubles(c['ws'])),
          ([for (final l in lines) l.width], doubles(c['widths'])),
        ]) {
          expect(got.length, want.length);
          for (var j = 0; j < got.length; j++) {
            if (got[j] == want[j]) continue;
            expect(got[j], closeTo(want[j], 1e-6), reason: why);
          }
        }
      }
    });
  }
  tearDownAll(() => printOnFailure('$cases cases'));
}
