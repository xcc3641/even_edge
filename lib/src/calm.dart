import 'dart:math' as math;
import 'dart:typed_data';

import 'solver.dart';
import 'words.dart';

// Costs are in ems squared: a line one em off the others costs 1.
const _far = 1.5;
const _near = 1.25;
const _jump = 0.3;
const _narrow = 0.45;
const _line = 20.0;
const _stub = 5.0;

/// A last line shorter than this much of the column looks left over.
const _short = 0.33;
const _orphan = 60.0;

// With a rag depth. Every em a line stops short of the measure costs [_fill],
// wherever in the paragraph it is, so a word moves down a line only when the
// break it leaves is worth more than the room it takes. On top of that a line
// that ends at the inner edge of the zone costs [_deep], and one further in
// [_past] for each em squared beyond it, with no end to it: room that has to
// be left is shared out over the lines, where a cost that stopped growing
// would empty one line to fill the rest. Lines are not held to the length of
// the one before, which would draw a full line in to match a short one. The
// first line is already short by its indent on the left, and [_lead] of that
// counts as room left on the right, so the line that opens a paragraph is not
// the one chosen to stop early.
const _fill = 1.0;
const _deep = 3.0;
const _past = 6.0;
const _lead = 0.5;

/// How far short of its aim a line may stop while another word would fit.
const _reach = 7.0;

/// The same with a rag depth, where nothing brings the aim nearer.
const _zoneReach = 12.0;

/// A line with its spacing drawn in as far as it may go costs this.
const _tight = 1.0;

/// The narrowest a word space is drawn in to, in em: the thin space that
/// typesetters hold to as the least between two words.
const _thin = 0.2;

/// Two lines running that begin with the same word, or end with it.
const _stack = 6.0;

double _bondCost(Bond bond) => switch (bond) {
  Bond.pause => 0,
  Bond.none => 0.8,
  Bond.dash => 0.4,
  Bond.medium => 1.4,
  Bond.preposition => 1.8,
  Bond.name => 6,
  Bond.head => 2.8,
  Bond.strong => 4.5,
  Bond.tail => 5.5,
  Bond.compound => 5,
  Bond.compoundStub => 10,
  Bond.pair => 40,
  Bond.enumerator => 14,
};

/// Breaks a paragraph so that its lines come out much the same length by
/// themselves and end where the sentence pauses. Spacing is left alone.
///
/// Not from the original, which leans on spacing. In a narrow column that puts
/// loose lines next to tight ones, and readers notice even a trace of it.
///
/// [held] are the ends of the first lines where those are settled already.
/// With [open] more text is to come, and the last line is no last line yet.
/// With [ragDepth] the lines keep to the measure and fill it first: a line
/// gives a word to the next only for a break that reads better, and ends
/// within that share of the measure.
/// With [squeeze] a line may draw its word spaces in by that share of each,
/// and with [track] its letters closer by that much of an em each, when that
/// lets it take one more word. Nothing is ever let out.
/// Null when the text cannot be set at this [measure].
List<SolvedLine>? solveCalm(
  Measured text,
  double measure, {
  List<int> held = const [],
  bool open = false,
  double? ragDepth,
  double squeeze = 0,
  double track = 0,
}) {
  final n = text.length, em = text.em;
  final pw = Float64List(n + 1), ps = Float64List(n + 1);
  final pc = Int32List(n + 1);
  for (var i = 0; i < n; i++) {
    pw[i + 1] = pw[i] + text.widths[i];
    ps[i + 1] = ps[i] + text.spaces[i];
    pc[i + 1] = pc[i] + text.letters[i];
  }
  double width(int a, int b) =>
      (a == 0 ? text.indent : 0) + pw[b] - pw[a] + ps[b - 1] - ps[a];

  // The word spaces of `[a, b)`.
  int gaps(int a, int b) {
    var count = 0;
    for (var i = a; i < b - 1; i++) {
      if (text.spaces[i] > 0) count++;
    }
    return count;
  }

  // What each of them can give up. All give the same, so the narrowest sets
  // what that is, and tracking has its share of that first.
  double give(int a, int b) {
    if (squeeze == 0) return 0;
    var least = double.infinity;
    for (var i = a; i < b - 1; i++) {
      final space = text.spaces[i];
      if (space > 0 && space < least) least = space;
    }
    if (!least.isFinite) return 0;
    return math.max(0, math.min(squeeze * least, least - (_thin + track) * em));
  }

  // What tracking takes off `[a, b)`. It moves the spaces as well as the
  // letters.
  double tracked(int a, int b) => track * em * (pc[b] - pc[a] + gaps(a, b));

  double room(int a, int b) => give(a, b) * gaps(a, b) + tracked(a, b);

  // How many of the first lines are settled, and where the rest starts.
  var from = 0;
  for (final end in held) {
    if (end <= from || end >= n) break;
    if (width(from, end) - measure > room(from, end)) break;
    from = end;
  }
  final settled = [
    for (final end in held)
      if (end <= from) end,
  ];

  final zone = ragDepth == null ? double.infinity : measure * ragDepth;
  final search = _Search(text, measure, width, room, settled, open, zone);
  var ends = zone.isFinite ? search.run(measure, double.infinity)?.ends : null;
  var low = double.infinity;
  // The length the lines aim for. A little inside the measure is fine.
  for (var inside = 0.0; zone.isInfinite && inside <= 5; inside += 0.5) {
    final aim = measure - inside * em;
    if (aim < measure * 0.75) break;
    final extra = _narrow * inside * inside;
    final found = search.run(aim, low - extra);
    if (found == null) continue;
    low = found.cost + extra;
    ends = found.ends;
  }
  if (ends == null) return null;
  final lines = <SolvedLine>[];
  var a = 0;
  for (final b in ends) {
    final over = math.max(0.0, width(a, b) - measure);
    // Letters and spaces draw in by the same share of what each may.
    final share = over > 0 ? over / room(a, b) : 0.0;
    lines.add(
      SolvedLine(
        a,
        b,
        width(a, b) - over - (a == 0 ? text.indent : 0),
        -share * track * em,
        -share * give(a, b),
      ),
    );
    a = b;
  }
  return lines;
}

class _Search {
  _Search(
    this.text,
    this.measure,
    this.width,
    this.room,
    this.settled,
    this.open,
    this.zone,
  ) : _bonds = Float64List.fromList([
        for (final bond in text.bonds) _bondCost(bond),
      ]);

  final Measured text;
  final double measure;
  final double Function(int a, int b) width;

  /// How much narrower the pieces `[a, b)` can be set than their [width].
  final double Function(int a, int b) room;
  final List<int> settled;
  final bool open;

  /// How far inside the measure a line may end at little cost. Infinite when
  /// the lines aim for a length instead.
  final double zone;
  final Float64List _bonds;

  bool _alike(int i, int j) {
    final words = text.words;
    return words.isNotEmpty && words[i].isNotEmpty && words[i] == words[j];
  }

  /// The cheapest breaks for lines aiming at [aim], if below [limit].
  ({double cost, List<int> ends})? run(double aim, double limit) {
    final n = text.length, em = text.em;
    // Lines found, and the cheapest way to each. Line 0 is the start.
    final at = <double>[0], long = <double>[0];
    final to = <int>[0], before = <int>[-1];
    final ending = List<List<int>?>.filled(n + 1, null)..[0] = [0];
    for (var a = 0; a < n; a++) {
      final sources = ending[a];
      if (sources == null) continue;
      final hold = settled.where((end) => end > a).firstOrNull;
      for (var b = hold ?? a + 1; b <= n; b++) {
        final last = b == n;
        final over = math.max(0.0, width(a, b) - measure);
        final w = width(a, b) - over;
        if (over > room(a, b)) {
          if (b == a + 1) return null; // One word wider than the column.
          break;
        }
        final off = (aim - w) / em;
        if (hold == null &&
            !last &&
            off > (zone.isFinite ? _zoneReach : _reach) &&
            width(a, b + 1) - measure <= room(a, b + 1)) {
          continue;
        }
        var cost = _line;
        if (hold == null && !last && a > 0 && _alike(a - 1, b - 1)) {
          cost += _stack;
        }
        if (over > 0) {
          final share = over / room(a, b);
          cost += _tight * share * share;
        }
        if (last && open) {
          // Whatever it is, it will not stay so.
        } else if (last) {
          if (n > 3 && b - a == 1) cost += _orphan;
          cost += _stub * math.max(0, 1 - w / (measure * _short));
        } else if (hold == null && zone.isFinite) {
          final short = measure - w;
          final part = short / zone;
          final lead = a == 0 ? _lead * text.indent : 0.0;
          final beyond = math.max(0.0, short + lead - zone) / em;
          cost +=
              _fill * short / em +
              _deep * part * part +
              _past * beyond * beyond +
              _bonds[b - 1];
        } else if (hold == null) {
          final far = math.max(0.0, off.abs() - _near);
          cost += off * off + _far * far * far + _bonds[b - 1];
        }
        var top = double.infinity, best = -1;
        for (final s in sources) {
          var c = at[s] + cost;
          if (a > 0) {
            final step = (w - long[s]) / em;
            if (zone.isInfinite && (!last || step > 0)) {
              c += _jump * step * step;
            }
            if (hold == null && _alike(to[before[s]], a)) c += _stack;
          }
          if (c < top) {
            top = c;
            best = s;
          }
        }
        if (top < limit) {
          (ending[b] ??= []).add(at.length);
          at.add(top);
          long.add(w);
          to.add(b);
          before.add(best);
        }
        if (hold != null) break;
      }
    }
    var done = -1;
    for (final s in ending[n] ?? const <int>[]) {
      if (done < 0 || at[s] < at[done]) done = s;
    }
    if (done < 0) return null;
    final cost = at[done];
    final ends = <int>[];
    for (var s = done; before[s] >= 0; s = before[s]) {
      ends.add(to[s]);
    }
    return (cost: cost, ends: ends.reversed.toList());
  }
}
