import 'package:even_edge/even_edge.dart';
import 'package:flutter/painting.dart';

final _word = RegExp(r'\S+');
final _dangling = RegExp(
  r'''^["'“‘(]*(?:a|an|the|I|Mr\.|Mrs\.|Ms\.|Dr\.|St\.|Prof\.)$''',
  caseSensitive: false,
);
final _number = RegExp(r'^[£$€]?\d[\d.,:]*$');
final _unit = RegExp(r'^(?:[kcm]?m|kg|g|ml|l|ft|lbs?|oz|mph|[ap]\.?m\.?)\b');
final _pause = RegExp(r'''[.,;:!?…—–]["'”’)]*$''');
final _shortEnd = RegExp(r'''^[\w’']{1,6}[.!?…]+["'”’)]*$''');

/// The words that ended up in the wrong place: alone on the last line, cut off
/// from the end of their sentence, or parted from the word they belong to.
///
/// Knows nothing of how the lines were made, so it judges plain `Text` and
/// `EvenEdgeText` alike.
List<TextRange> awkwardWords(EvenEdgeLayout layout) {
  final found = <TextRange>[];
  final lines = layout.lines;
  for (var i = 0; i + 1 < lines.length; i++) {
    if (lines[i].endsParagraph) continue;
    final above = _wordsOf(layout, lines[i]);
    final below = _wordsOf(layout, lines[i + 1]);
    if (above.isEmpty || below.isEmpty) continue;
    final last = above.last, first = below.first;
    final end = layout.text.substring(last.start, last.end);
    final start = layout.text.substring(first.start, first.end);
    if (lines[i + 1].endsParagraph && below.length == 1 ||
        !_pause.hasMatch(end) && _shortEnd.hasMatch(start)) {
      found.add(first);
    } else if (_dangling.hasMatch(end) ||
        _number.hasMatch(end) && _unit.hasMatch(start)) {
      found.add(last);
    }
  }
  return found;
}

List<TextRange> _wordsOf(EvenEdgeLayout layout, EvenEdgeLine line) => [
  for (final m in _word.allMatches(layout.text.substring(line.start, line.end)))
    TextRange(start: line.start + m.start, end: line.start + m.end),
];
