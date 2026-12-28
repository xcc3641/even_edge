// Ported from Good Rag (engine.js, `search`), MIT, (c) 2026 Jean Chen.
//
// The arithmetic keeps the original's order of operations, so the same widths
// give the same breaks down to the last bit. test/parity_test.dart holds it to
// that. What differs is how much is looked at: the original sets the paragraph
// against every edge in full, this one skips whatever cannot win.
import 'dart:math' as math;
import 'dart:typed_data';

import 'options.dart';
import 'words.dart';

/// What each thing costs the eye, in (% of the measure)^2.
class _Eye {
  const _Eye({
    required this.dent,
    required this.space,
    required this.jump,
    required this.strong,
    required this.preposition,
    required this.medium,
    required this.name,
  });

  final double dent, space, jump, strong, preposition, medium, name;

  static const natural = _Eye(
    dent: 3,
    space: 80,
    jump: 60,
    strong: 25,
    preposition: 14,
    medium: 4,
    name: 10,
  );
  static const meticulous = _Eye(
    dent: 8,
    space: 24,
    jump: 110,
    strong: 25,
    preposition: 5,
    medium: 1,
    name: 4,
  );

  double of(Bond bond) => switch (bond) {
    Bond.none => 0,
    Bond.strong => strong,
    Bond.preposition => preposition,
    Bond.name => name,
    Bond.medium => medium,
    Bond.enumerator => strong * 4,
    Bond.compound => _compound,
    Bond.compoundStub => _compound * 2,
    // Never asked for: the original knows none of these.
    Bond.dash || Bond.pause || Bond.tail || Bond.head || Bond.pair => 0,
  };
}

/// A small step between neighbouring line ends, in ems. Lines that end closer
/// together than this look justified by accident.
const _step = 0.4;
const _flush = 150.0;
const _reach = 4.0;
const _deep = 1200.0;
const _pair = 400.0;
const _swing = 600.0;
const _easy = 0.5;
const _fine = 2;
const _compound = 200.0;

/// Kept free at the end of every line.
const _safety = 0.4;

/// Edges tried: the measure, and 1% to 16% inside it.
const edgeCount = 17;

/// A paragraph, measured.
class Measured {
  Measured({
    required this.widths,
    required this.spaces,
    required this.letters,
    required this.bonds,
    required this.em,
    this.indent = 0,
    this.words = const [],
  });

  /// Width of each piece.
  final List<double> widths;

  /// Width of the space after each piece. 0 inside a compound and at the end.
  final List<double> spaces;

  /// Letters in each piece, as tracking counts them.
  final List<int> letters;

  /// What a break after each piece would split.
  final List<Bond> bonds;

  final double em;

  /// Room taken before the first piece.
  final double indent;

  /// Each piece in lower case, without its punctuation, to tell when a word
  /// comes back. Empty when that is not looked at.
  final List<String> words;

  int get length => widths.length;
}

/// One line as solved: pieces `[start, end)` and the spacing that brings them
/// to [width].
class SolvedLine {
  const SolvedLine(
    this.start,
    this.end,
    this.width,
    this.letterSpacing,
    this.wordSpacing,
  );

  final int start;
  final int end;

  /// Without the first line's indent.
  final double width;

  /// Added per letter and per word space, in pixels.
  final double letterSpacing;
  final double wordSpacing;
}

double _gapCost(double d, double dent) {
  final o = math.max(0.0, d - 4);
  return d * d + dent * o * o;
}

double _deepCost(double x) {
  x = math.max(0.0, x - 2 * _step);
  return _deep * x * x;
}

/// A paragraph set against one edge.
class _Setting {
  const _Setting(this.cost, this.columnCost, this.lines);

  final double cost;

  /// What this edge costs the paragraph as part of a column.
  final double columnCost;
  final List<SolvedLine> lines;
}

/// Finds the evenest edge for one paragraph at one measure.
///
/// Tries a few edges at or just inside the measure. For each, dynamic
/// programming over pairs of lines finds the breaks whose lines land closest
/// to it, weighing the spacing that takes, how much spacing changes between
/// neighbours, and the phrases that would be split.
class ParagraphSolver {
  ParagraphSolver(this.text, this.measure, EvenEdgeOptions options)
    : _eye = switch (options.level) {
        EvenEdgeLevel.calm || EvenEdgeLevel.natural => _Eye.natural,
        EvenEdgeLevel.meticulous => _Eye.meticulous,
      },
      _track = options.maxTracking / 1000,
      _word = options.maxWordSpacing / 100,
      _n = text.length,
      _pw = Float64List(text.length + 1),
      _ps = Float64List(text.length + 1),
      _pc = Int32List(text.length + 1),
      _pg = Int32List(text.length + 1),
      _bond = Float64List(text.length),
      _compoundRun = Int32List(text.length + 1) {
    for (var i = 0; i < _n; i++) {
      final joined = text.bonds[i].insideWord;
      _pw[i + 1] = _pw[i] + text.widths[i];
      _ps[i + 1] = _ps[i] + text.spaces[i];
      _pc[i + 1] = _pc[i] + text.letters[i];
      _pg[i + 1] = _pg[i] + (joined ? 0 : 1);
      _bond[i] = _eye.of(text.bonds[i]);
      _compoundRun[i + 1] = i > 0 && text.bonds[i - 1].insideWord
          ? _compoundRun[i] + 1
          : 1;
    }
  }

  final Measured text;
  final double measure;
  final _Eye _eye;
  final double _track, _word;
  final int _n;

  // Prefix sums of widths, spaces, letters and gaps.
  final Float64List _pw, _ps;
  final Int32List _pc, _pg;
  final Float64List _bond;

  /// How many pieces, counted back from each, belong to its compound.
  final Int32List _compoundRun;

  double _edge(int e) => measure - _safety - measure * e * 0.01;

  // The line last weighed.
  bool _over = false;
  double _width = 0, _inside = 0, _spread = 0, _gap = 0, _tight = 0, _cost = 0;

  /// Weighs pieces `[a, b)` as a line reaching for [edge], or [k] steps inside
  /// it. False when they do not fit however tight.
  bool _weigh(int a, int b, double edge, double k) {
    final em = text.em, last = b == _n;
    final full = a == 0 ? edge - text.indent : edge;
    final target = full - k * (_step * em);
    final gaps = _pg[b - 1] - _pg[a];
    final natural = _pw[b] - _pw[a] + _ps[b - 1] - _ps[a];
    final letters = _pc[b] - _pc[a] + gaps;
    final spaces = gaps != 0 ? _ps[b - 1] - _ps[a] : 0.0;
    var u = 0.0;
    _over = false;
    if (natural > target || (!last && natural < target)) {
      final reach =
          (_word > 0 ? spaces * _word : 0.0) +
          (_track > 0 ? letters * em * _track : 0.0);
      if (natural > target) {
        u = reach > 0 ? -(natural - target) / reach : -9;
        if (u < -1.0001) {
          if (b - a > 1) return false;
          _over = true;
          _width = natural;
          _cost = _overCost;
          _tight = _gap = _spread = _inside = 0;
          return true;
        }
      } else {
        u = reach > 0 ? math.min(1.0, (target - natural) / reach) : 0;
      }
    }
    _gap = gaps == 0 || _word == 0 ? 0 : u * _word * spaces / gaps;
    _spread = u * _track * em;
    _width = natural + gaps * _gap + letters * _spread;
    _inside = full - _width;
    _tight = _spread / em * 50;
    _cost =
        _eye.space * _tight * _tight +
        (last
            ? 0
            : _gapCost((full - _width) / measure * 100, _eye.dent) +
                  _deepCost(_inside / em)) +
        (last ? 0 : _bond[b - 1]);
    if (last) _cost += _stubCost(a, b, natural);
    return true;
  }

  static const _overCost = 400.0;

  /// A last line of one word, or a stub of one.
  double _stubCost(int a, int b, double natural) => _n <= 3
      ? 0
      : (b - a <= _compoundRun[b] ? 9000 : 0) +
            (natural < 0.25 * measure ? 60 : 0);

  /// Far too short, and the next word fits as well.
  bool _tooShort(int a, int b, double edge) {
    if (b + 1 >= _n) return false;
    final longer = _pw[b + 1] - _pw[a] + _ps[b] - _ps[a];
    return longer < edge * 0.5 && (a > 0 || longer < edge - text.indent);
  }

  final _floors = List<Float64List?>.filled(edgeCount, null);

  /// The least the lines from each piece on can cost against edge [e], leaving
  /// out what neighbouring lines cost each other. Cheap, and never too much.
  Float64List _floorsOf(int e) {
    final known = _floors[e];
    if (known != null) return known;
    final edge = _edge(e), em = text.em, percent = 100 / measure;
    final floor = Float64List(_n + 1);
    for (var a = _n - 1; a >= 0; a--) {
      final full = a == 0 ? edge - text.indent : edge;
      var least = double.infinity;
      for (var b = a + 1; b <= _n; b++) {
        if (_tooShort(a, b, edge)) continue;
        final gaps = _pg[b - 1] - _pg[a];
        final natural = _pw[b] - _pw[a] + _ps[b - 1] - _ps[a];
        final off = full - natural;
        final reach =
            (gaps != 0 ? (_ps[b - 1] - _ps[a]) * _word : 0.0) +
            (_pc[b] - _pc[a] + gaps) * em * _track;
        // Tracking, in twentieths of the +-20 scale, per pixel gained.
        final pull = reach > 0 ? _track * 50 / reach : 0.0;
        double cost;
        if (off < 0) {
          if (reach <= 0 || off / reach < -1.0001) {
            if (b - a > 1) break;
            cost = _overCost;
          } else {
            cost = _eye.space * off * off * pull * pull;
          }
        } else if (b == _n) {
          cost = 0;
        } else {
          // Either it stops short, or it is spaced to reach further. The best
          // mix of the two, and at least what no spacing can close.
          final open = percent * percent, spaced = _eye.space * pull * pull;
          final rest = math.max(0.0, off - reach);
          cost = math.max(
            off * off * open * spaced / (open + spaced),
            _gapCost(rest * percent, _eye.dent) + _deepCost(rest / em),
          );
        }
        cost += b == _n ? _stubCost(a, b, natural) : _bond[b - 1];
        least = math.min(least, cost + floor[b]);
      }
      floor[a] = least;
    }
    return _floors[e] = floor;
  }

  /// The least edge [e] can cost.
  double floor(int e) => _floorsOf(e)[0] + e * e * 1.5;

  // Lines set, and the cheapest way to each: a list for every piece one could
  // end at, linked in the order they were found. Line 0 is the start.
  var _at = Float64List(0), _tightAt = Float64List(0);
  var _insideAt = Float64List(0);
  var _from = Int32List(0), _to = Int32List(0), _kAt = Int32List(0);
  var _prev = Int32List(0), _next = Int32List(0);

  void _grow(int size) {
    Float64List doubles(Float64List old) => Float64List(size)..setAll(0, old);
    Int32List ints(Int32List old) => Int32List(size)..setAll(0, old);
    _at = doubles(_at);
    _tightAt = doubles(_tightAt);
    _insideAt = doubles(_insideAt);
    _from = ints(_from);
    _to = ints(_to);
    _kAt = ints(_kAt);
    _prev = ints(_prev);
    _next = ints(_next);
  }

  final _known = List<_Setting?>.filled(edgeCount, null);

  /// Sets the paragraph against edge [e], or gives null if that costs more
  /// than [limit].
  _Setting? _set(int e, double limit) {
    final known = _known[e];
    if (known != null) return known;
    final least = floor(e);
    if (least > limit) return null;
    // Guess what it will cost and leave out all that costs more. A guess that
    // was too low finds nothing, and is raised.
    for (var guess = least * 1.5 + 60; ; guess = guess * 2.5) {
      final all = guess >= limit;
      final found = _search(e, all ? limit : guess);
      if (found != null) return _known[e] = found;
      if (all) return null;
    }
  }

  _Setting? _search(int e, double limit) {
    final n = _n, em = text.em, edge = _edge(e), floor = _floorsOf(e);
    final step = _step * em, jump = _eye.jump;
    // Rounding must not cost a line its place.
    final most = limit - e * e * 1.5 + 1e-6 * (1 + limit.abs());
    final first = Int32List(n + 1)..fillRange(0, n + 1, -1);
    final latest = Int32List(n + 1)..fillRange(0, n + 1, -1);
    if (_at.isEmpty) _grow(256);
    var count = 1;
    _at[0] = 0;
    _prev[0] = -1;
    _next[0] = -1;
    first[0] = 0;
    for (var a = 0; a < n; a++) {
      if (first[a] < 0) continue;
      var cheapest = double.infinity;
      for (var s = first[a]; s >= 0; s = _next[s]) {
        cheapest = math.min(cheapest, _at[s]);
      }
      for (var b = a + 1; b <= n; b++) {
        if (_tooShort(a, b, edge)) continue;
        if (!_weigh(a, b, edge, 0)) break;
        final last = b == n, over = _over;
        var was = double.nan;
        for (var k = 0; k < 4 * _fine; k++) {
          if (k > 0) {
            if (last || over) break;
            if (!_weigh(a, b, edge, k / _fine) || _over) break;
          }
          final inside = _inside, tight = _tight, cost = _cost;
          // It cannot reach that far: the same line again.
          if ((inside - was).abs() < 0.5) continue;
          was = inside;
          if (cheapest + cost + floor[b] > most) continue;
          var top = double.infinity;
          var from = -1;
          for (var s = first[a]; s >= 0; s = _next[s]) {
            var c = _at[s] + cost;
            if (c >= top) continue;
            final before = _prev[s];
            if (before >= 0) {
              if (!last) {
                final dt = (_tightAt[s] - tight).abs();
                final sw = dt > _easy ? dt - _easy : 0.0;
                c += jump * (dt * dt) + _swing * (sw * sw);
                if (c >= top) continue;
              }
              final near = (_insideAt[s] - inside).abs();
              final both =
                  math.min(_insideAt[s], last ? 0.0 : inside) / em - 0.8;
              if (both > 0) c += _pair * math.min(1.0, both * 2.5);
              if (near < step - 0.5) c += _flush * (1 - near / step * 0.5);
              // In, out, in, out is a pattern too.
              if (_prev[before] >= 0 &&
                  (_insideAt[before] - inside).abs() < step / 2) {
                c += 8;
              }
              if (c >= top) continue;
            }
            top = c;
            from = s;
          }
          if (top + floor[b] > most) continue;
          if (count == _at.length) _grow(count * 2);
          _at[count] = top;
          _tightAt[count] = tight;
          _insideAt[count] = inside;
          _from[count] = a;
          _to[count] = b;
          _kAt[count] = k;
          _prev[count] = from;
          _next[count] = -1;
          if (first[b] < 0) {
            first[b] = count;
          } else {
            _next[latest[b]] = count;
          }
          latest[b] = count++;
        }
      }
    }
    var done = first[n];
    if (done < 0) return null;
    for (var s = _next[done]; s >= 0; s = _next[s]) {
      if (_at[s] < _at[done]) done = s;
    }
    final cost = _at[done] + e * e * 1.5; // A narrower column costs a little.
    // For the column: how far inside the edge the longest line stops, so the
    // paragraph would look narrower than its neighbours.
    var near = double.infinity;
    final lines = <SolvedLine>[];
    for (var s = done; _prev[s] >= 0; s = _prev[s]) {
      if (s != done) near = math.min(near, math.max(0.0, _insideAt[s]));
      _weigh(_from[s], _to[s], edge, _kAt[s] / _fine);
      lines.add(SolvedLine(_from[s], _to[s], _width, _spread, _gap));
    }
    near = near.isInfinite ? 0 : near / measure * 100;
    return _Setting(
      cost,
      cost + _reach * near * near,
      lines.reversed.toList(growable: false),
    );
  }

  /// The paragraph set against edge [e], whatever it costs.
  ({double cost, double columnCost, List<SolvedLine> lines}) at(int e) {
    final s = _set(e, double.infinity)!;
    return (cost: s.cost, columnCost: s.columnCost, lines: s.lines);
  }

  /// The edge that suits the paragraph on its own.
  late final int best = _lowest(floor, (e, limit) => _set(e, limit)?.cost);
}

/// The edge that costs paragraphs stacked in one column the least together, or
/// the one that suits a single paragraph best.
int agreedEdge(List<ParagraphSolver> column) {
  if (column.length == 1) return column.single.best;
  double floor(int e) => column.fold(0, (sum, p) => sum + p.floor(e));
  return _lowest(floor, (e, limit) {
    // What is left for each once the others have cost their least.
    var spare = limit - floor(e);
    var total = 0.0;
    for (final p in column) {
      final least = p.floor(e);
      final cost = p._set(e, least + spare)?.columnCost;
      if (cost == null) return null;
      spare -= cost - least;
      total += cost;
    }
    return total;
  });
}

/// The edge with the lowest cost, the widest of equals. Looks at the most
/// promising first and stops where [floor] rules out the rest.
int _lowest(
  double Function(int e) floor,
  double? Function(int e, double limit) costOf,
) {
  final floors = [for (var e = 0; e < edgeCount; e++) floor(e)];
  final order = [for (var e = 0; e < edgeCount; e++) e]
    ..sort((x, y) => floors[x].compareTo(floors[y]));
  var best = 0, low = double.infinity;
  for (final e in order) {
    if (floors[e] > low) break;
    final cost = costOf(e, low);
    if (cost == null) continue;
    if (cost < low || (cost == low && e < best)) {
      low = cost;
      best = e;
    }
  }
  return best;
}
