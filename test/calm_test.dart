import 'package:even_edge/src/calm.dart';
import 'package:even_edge/src/solver.dart';
import 'package:even_edge/src/words.dart';
import 'package:flutter_test/flutter_test.dart';

/// Nine words of one width, three or four to a line.
Measured _nine(List<String> words, {double em = 40}) => Measured(
  widths: List.filled(9, 30),
  spaces: [...List.filled(8, 10.0), 0],
  letters: List.filled(9, 3),
  bonds: List.filled(9, Bond.none),
  em: em,
  words: words,
);

List<int> _ends(List<SolvedLine>? lines) => [for (final l in lines!) l.end];

void main() {
  test('a dash is a place to break only where Flutter breaks after it', () {
    List<String> pieces(String text) => [
      for (final p in splitWords(
        text,
        0,
        text.length,
        breakCompounds: true,
        ownRules: true,
      ))
        text.substring(p.start, p.end),
    ];
    expect(pieces('at them—I was'), ['at', 'them—', 'I', 'was']);
    expect(pieces('at them—“I was'), ['at', 'them—“I', 'was']);
    expect(pieces('at them—‘I was'), ['at', 'them—‘I', 'was']);
  });

  test('a word does not begin two lines running if another way is close', () {
    final plain = _nine(['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i']);
    final again = _nine(['a', 'b', 'c', 'the', 'e', 'f', 'the', 'h', 'i']);
    expect(_ends(solveCalm(plain, 160)), [3, 6, 9]);
    expect(_ends(solveCalm(again, 160)), isNot([3, 6, 9]));
  });

  test('nor end them', () {
    final again = _nine(['a', 'b', 'the', 'd', 'e', 'the', 'g', 'h', 'i']);
    expect(_ends(solveCalm(again, 160)), isNot([3, 6, 9]));
  });

  group('word spaces that may draw in', () {
    // Four words are 150 wide, five are 190.
    final text = _nine(['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i']);

    test('let a line take one more word', () {
      expect(_ends(solveCalm(text, 186)), hasLength(3));
      final lines = solveCalm(text, 186, squeeze: 0.15)!;
      expect(_ends(lines), [5, 9]);
      expect(lines.first.width, 186);
      expect(lines.first.wordSpacing, closeTo(-1, 1e-9));
      expect(lines.last.wordSpacing, 0);
    });

    test('never by more than their share', () {
      expect(_ends(solveCalm(text, 183, squeeze: 0.15)), hasLength(3));
    });

    test('never to less than a fifth of an em', () {
      // The spaces are 10 wide, and at this size may come down to 9.2.
      final large = _nine([
        'a',
        'b',
        'c',
        'd',
        'e',
        'f',
        'g',
        'h',
        'i',
      ], em: 46);
      expect(_ends(solveCalm(large, 186, squeeze: 0.15)), hasLength(3));
      final lines = solveCalm(large, 187, squeeze: 0.15)!;
      expect(_ends(lines), [5, 9]);
      expect(lines.first.wordSpacing, closeTo(-0.75, 1e-9));
    });

    test('are left alone in a line that fits', () {
      for (final line in solveCalm(text, 160, squeeze: 0.15)!) {
        expect(line.wordSpacing, 0);
      }
    });
  });

  group('letters that may draw closer', () {
    // Four words are 150 wide, five are 190: 15 letters and 4 spaces, so
    // 19 places for tracking, each good for 0.4 at this size.
    final text = _nine(['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i']);

    test('let a line take one more word', () {
      final lines = solveCalm(text, 186, track: 0.01)!;
      expect(_ends(lines), [5, 9]);
      expect(lines.first.width, 186);
      expect(lines.first.letterSpacing, closeTo(-4 / 19, 1e-9));
      expect(lines.first.wordSpacing, 0);
      expect(lines.last.letterSpacing, 0);
    });

    test('never by more than they may', () {
      expect(_ends(solveCalm(text, 182, track: 0.01)), hasLength(3));
    });

    test('share the work with the spaces', () {
      // The spaces can give 4 x 1.5 and the letters 19 x 0.4: 13.6 in all.
      expect(
        _ends(solveCalm(text, 176, squeeze: 0.15, track: 0.01)),
        hasLength(3),
      );
      final lines = solveCalm(text, 177, squeeze: 0.15, track: 0.01)!;
      expect(_ends(lines), [5, 9]);
      final share = 13 / 13.6;
      expect(lines.first.letterSpacing, closeTo(-0.4 * share, 1e-9));
      expect(lines.first.wordSpacing, closeTo(-1.5 * share, 1e-9));
    });

    test('leave the spaces a fifth of an em between them', () {
      // At this size a space of 10 may come down to 8.8, tracking and all:
      // the spaces give 4 x 0.76 and the letters 19 x 0.44, 11.4 in all.
      final large = _nine([
        'a',
        'b',
        'c',
        'd',
        'e',
        'f',
        'g',
        'h',
        'i',
      ], em: 44);
      expect(
        _ends(solveCalm(large, 178, squeeze: 0.15, track: 0.01)),
        hasLength(3),
      );
      final lines = solveCalm(large, 179, squeeze: 0.15, track: 0.01)!;
      expect(_ends(lines), [5, 9]);
      final line = lines.first;
      expect(line.wordSpacing, lessThan(0));
      expect(
        10 + line.wordSpacing + line.letterSpacing,
        greaterThanOrEqualTo(8.8 - 1e-9),
      );
    });

    test('are left alone in a line that fits', () {
      for (final line in solveCalm(text, 160, track: 0.01)!) {
        expect(line.letterSpacing, 0);
      }
    });
  });
}
