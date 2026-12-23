// Ported from Good Rag (rag-core.jsxinc, engine.js), MIT, (c) 2026 Jean Chen.

/// What a line break after a word would split.
enum Bond {
  none,

  /// "a | party", "Mr. | Smith", "12 | pt".
  strong,

  /// "of | records", "your | typeface".
  preposition,

  /// Two capitalised words mid-sentence.
  name,

  /// "and | then", "I | am".
  medium,

  /// "1. | what it numbers".
  enumerator,

  /// After the hyphen inside a compound: "one-|click".
  compound,

  /// The same, leaving a stub of one or two letters: "in-|person".
  compoundStub,

  /// After a dash with no space around it: "wait—|what".
  dash,

  /// "by the door, | just in case", where the sentence pauses by itself.
  pause,

  /// "painting | it.", a short word cut off from the end of its sentence.
  tail,

  /// "It was late. She | went", a sentence that has only just begun.
  head,

  /// "Mrs. | Pemberton", "4 | p.m.": two halves of one thing.
  pair;

  bool get insideWord =>
      this == compound || this == compoundStub || this == dash;
}

/// A piece of text no line break may fall inside: a word, or the part of a
/// compound up to its hyphen.
class Piece {
  const Piece(this.start, this.end, this.bond);

  final int start;
  final int end;

  /// What a break after this piece would split.
  final Bond bond;
}

Set<String> _set(String words) => words.split(' ').toSet();

// The original keeps possessives with the prepositions in the browser: they
// are held together, but give way before "a" or "the" do.
final _strongAfter = _set(
  'a an the this these those every each no mr mrs ms dr st mt vs p pp no. fig',
);
final _prepositionAfter = _set(
  'of to in on at by for with from into onto upon about over under than via '
  'per like my your his her its our their',
);
final _mediumAfter = _set(
  'and or but nor as if so i we you he she it they is am are was were be been '
  'not very more most such',
);

final _word = RegExp(
  r'[^ \t\n\r\f\v\u1680\u2000-\u2006\u2008-\u200a\u205f]+',
  unicode: true,
);
final _hyphen = RegExp(r'\p{L}[-\u2010](?=\p{L})', unicode: true);
final _joiningDash = RegExp(
  r'(?<=[\p{L}\p{N},.!?\u2019\u201D])\u2014(?=[\p{L}\p{N}\u2018\u201C])',
  unicode: true,
);
final _leadingLetters = RegExp(r'^\p{L}*', unicode: true);
final _letter = RegExp(r'\p{L}', unicode: true);
final _openers = RegExp(r'''^[(\["'\u2018\u201C]+''');
final _closers = RegExp(r'''[)\]"'\u2019\u201D]+$''');
final _punctuated = RegExp(r'[,;:.!?]$');
final _abbreviation = RegExp(r'^(mr|mrs|ms|dr|st|mt|no|p|pp|fig)\.$');
final _number = RegExp(r'^[($\u00A3\u20AC]?[0-9][0-9.,:/%]*$');
final _capital = RegExp(r'''^["'\u2018\u201C(]?[A-Z]''');
final _sentenceEnd = RegExp(r'''[.!?]["'\u2019\u201D)]?$''');
final _clauseEnd = RegExp(r'''[,;:]["'\u2019\u201D)]?$''');
final _title = RegExp(r'''^[("'\u2018\u201C]*(Mr|Mrs|Ms|Dr|St|Prof)\.?$''');
final _unit = RegExp(
  r'^(?:[kcm]?m|m?[gl]|kg|ft|lb|lbs|oz|mph|km/h|[ap]\.?m\.?|\u00b0[CF]?|%)'
  r'''[.,;:!?"'\u2019\u201D)]*$''',
);
final _tail = RegExp(
  r'''^[\p{L}\p{N}\u2019']{1,6}[.!?\u2026,;:]+["'\u2019\u201D)]*$''',
  unicode: true,
);
final _pauses = RegExp(
  r'''(?:[,;:.!?\u2026]["'\u2019\u201D)]*|^[\u2013\u2014-])$''',
);
final _address = RegExp(r'://|^www\.|@');
final _lowercase = RegExp(r'^\p{Ll}', unicode: true);
final _dash = RegExp(r'^[\u2013\u2014\-]');
final _lone = RegExp(r'^[A-Za-z&]$');
final _enumerator = RegExp(
  r'^(?:[(\uff08]?(?:\d{1,3}|[a-zA-Z])[.)\uff09]|[\u2022\u25cf\u25aa\u25e6\u00b7*-])$',
);
final _weightless = RegExp(r'[\p{M}\p{Cf}\ufffc]', unicode: true);

/// Scripts the original treats on their own terms (no spaces between words,
/// joined letters, right to left). This port leaves them to Flutter.
final _unsupported = RegExp(
  r'[\u0590-\u08ff\u0900-\u0dff\u0e00-\u0fff\u1000-\u109f\u1100-\u11ff'
  r'\u1200-\u139f\u1780-\u18af\u2e80-\u9fff\ua960-\ua97f\uac00-\ud7ff'
  r'\uf900-\ufdff\ufe30-\ufe4f\ufe70-\ufefc\uff00-\uffef'
  r'\u{1e900}-\u{1e95f}\u{20000}-\u{3ffff}]',
  unicode: true,
);

bool isSupported(String text) => !_unsupported.hasMatch(text);

/// Letters as tracking counts them: an accent takes no space of its own, and
/// neither does an inline widget.
int letterCount(String s) => s.replaceAll(_weightless, '').runes.length;

/// Splits `text[start, end)` into pieces, with what each break would split.
///
/// [isGlued] tells whether the text on both sides of an offset must stay on
/// one line. With [ownRules] a line may also end after a dash that joins two
/// words, the ends and beginnings of sentences are minded, and web addresses
/// are not split, none of which the original does.
List<Piece> splitWords(
  String text,
  int start,
  int end, {
  required bool breakCompounds,
  bool ownRules = false,
  bool Function(int offset)? isGlued,
}) {
  final words = <(int, int)>[];
  for (final m in _word.allMatches(text.substring(start, end))) {
    final from = start + m.start, to = start + m.end;
    if (words.isNotEmpty && isGlued != null && isGlued(from)) {
      words.last = (words.last.$1, to);
    } else {
      words.add((from, to));
    }
  }
  final said = [
    for (final (a, b) in words) text.substring(a, b).replaceAll('\ufffc', ''),
  ];
  final pieces = <Piece>[];
  for (var i = 0; i < words.length; i++) {
    final (a, b) = words[i];
    var from = a;
    final whole = text.substring(a, b);
    final cuts = [
      if (breakCompounds && !(ownRules && _address.hasMatch(whole)))
        ..._compoundCuts(whole),
      if (ownRules)
        for (final m in _joiningDash.allMatches(whole)) (m.end, Bond.dash),
    ];
    if (ownRules) cuts.sort((x, y) => x.$1.compareTo(y.$1));
    for (final (at, bond) in cuts) {
      if (isGlued != null && isGlued(a + at)) continue;
      pieces.add(Piece(from, a + at, bond));
      from = a + at;
    }
    // The original looks one word back, and for a compound's last part that
    // is the compound itself.
    final before = from > a ? said[i] : (i > 0 ? said[i - 1] : null);
    var bond = i + 1 < words.length
        ? bondBetween(said[i], said[i + 1], before)
        : Bond.none;
    if (ownRules && i + 1 < words.length && bond != Bond.enumerator) {
      final pauses = _pauses.hasMatch(said[i]);
      if (_title.hasMatch(said[i]) ||
          _number.hasMatch(said[i]) && _unit.hasMatch(said[i + 1])) {
        bond = Bond.pair;
      } else if (!pauses && _tail.hasMatch(said[i + 1])) {
        bond = Bond.tail;
      } else if (bond != Bond.strong &&
          i > 0 &&
          _sentenceEnd.hasMatch(said[i - 1]) &&
          !_sentenceEnd.hasMatch(said[i]) &&
          !_lowercase.hasMatch(said[i])) {
        bond = Bond.head;
      } else if (bond == Bond.none && pauses) {
        bond = Bond.pause;
      }
    }
    pieces.add(Piece(from, b, bond));
  }
  return pieces;
}

List<(int, Bond)> _compoundCuts(String word) {
  final cuts = <(int, Bond)>[];
  for (final m in _hyphen.allMatches(word)) {
    final before = _letter
        .allMatches(word.substring(cuts.isEmpty ? 0 : cuts.last.$1, m.end))
        .length;
    final after = _leadingLetters
        .firstMatch(word.substring(m.end))!
        .group(0)!
        .length;
    cuts.add((
      m.end,
      before < 3 || after < 3 ? Bond.compoundStub : Bond.compound,
    ));
  }
  return cuts;
}

/// What a break between [word] and [next] would split.
Bond bondBetween(String word, String next, String? before) {
  if (_enumerator.hasMatch(word)) return Bond.enumerator;
  final clean = word
      .toLowerCase()
      .replaceFirst(_openers, '')
      .replaceFirst(_closers, '');
  final punctuated = _punctuated.hasMatch(clean);
  if (_dash.hasMatch(next)) return Bond.strong;
  if (!punctuated && _strongAfter.contains(clean)) return Bond.strong;
  if (_abbreviation.hasMatch(clean)) return Bond.strong;
  if (_number.hasMatch(word) && !punctuated) return Bond.strong;
  if (_lone.hasMatch(word)) return Bond.strong;
  if (!punctuated && _prepositionAfter.contains(clean)) return Bond.preposition;
  if (!punctuated && _mediumAfter.contains(clean)) return Bond.medium;
  if (_sentenceEnd.hasMatch(word) || _clauseEnd.hasMatch(word)) {
    return Bond.none;
  }
  if (before != null &&
      _capital.hasMatch(word) &&
      _capital.hasMatch(next) &&
      !_sentenceEnd.hasMatch(before)) {
    return Bond.name;
  }
  return Bond.none;
}
