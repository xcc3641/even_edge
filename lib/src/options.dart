import 'package:flutter/foundation.dart';

/// How the edge is evened out.
enum EvenEdgeLevel {
  /// With line breaks alone: letters and spaces are never touched, unless
  /// [EvenEdgeOptions.maxTracking] or [EvenEdgeOptions.maxWordSpacing] let a
  /// line draw in. Lines
  /// end where the sentence pauses if they can, and no word is left by itself
  /// at the end. The edge stays a little ragged, but nothing looks worked on,
  /// so this suits narrow columns.
  calm(tracking: 0, wordSpacing: 0),

  /// The original's gentler level: a near straight edge, from up to 10/1000 em
  /// of tracking and 10% of word space. In narrow columns that can show.
  natural(tracking: 10, wordSpacing: 10),

  /// The evenest edge, and the default of the original. Up to 20/1000 em of
  /// tracking and 20% of word space, enough for a loose line next to a tight
  /// one to show.
  meticulous(tracking: 20, wordSpacing: 20);

  const EvenEdgeLevel({required this.tracking, required this.wordSpacing});

  /// The level's own [EvenEdgeOptions.maxTracking].
  final double tracking;

  /// The level's own [EvenEdgeOptions.maxWordSpacing].
  final double wordSpacing;
}

/// What the line breaker may do.
@immutable
class EvenEdgeOptions {
  /// With nothing given: line breaks alone, as [EvenEdgeLevel.calm] sets them.
  const EvenEdgeOptions({
    this.enabled = true,
    this.level = EvenEdgeLevel.calm,
    double? maxTracking,
    double? maxWordSpacing,
    this.breakCompounds = true,
    this.ragDepth,
  }) : assert(
         ragDepth == null || (ragDepth > 0 && ragDepth <= 0.5),
         'ragDepth is a share of the width, above 0 and up to 0.5',
       ),
       assert(
         maxTracking == null || (maxTracking >= 0 && maxTracking <= 20),
         'maxTracking is 0 to 20, in 1/1000 em',
       ),
       assert(
         maxWordSpacing == null ||
             (maxWordSpacing >= 0 && maxWordSpacing <= 20),
         'maxWordSpacing is 0 to 20, in percent of a space',
       ),
       _maxTracking = maxTracking,
       _maxWordSpacing = maxWordSpacing;

  /// Leaves the text exactly as Flutter sets it.
  static const off = EvenEdgeOptions(enabled: false);

  /// When false the text wraps as in a plain `Text`.
  final bool enabled;

  /// How far to go for an even edge.
  final EvenEdgeLevel level;

  final double? _maxTracking;
  final double? _maxWordSpacing;

  /// How far letter spacing may move from the text's own, either way, in
  /// 1/1000 em (0 to 20). Defaults to the level's.
  ///
  /// With [EvenEdgeLevel.calm] the letters only ever draw closer, as the
  /// spaces do with [maxWordSpacing]: in a line that can take one more word
  /// that way, while the other lines stay as they are. Up to 10 does not
  /// show.
  double get maxTracking => _maxTracking ?? level.tracking;

  /// How far a word space may grow or shrink, in percent of a normal space
  /// (0 to 20). Defaults to the level's.
  ///
  /// With [EvenEdgeLevel.calm] the spaces only ever shrink, in a line that
  /// can take one more word that way, and the other lines stay as they are.
  /// That fills the column better, most of all a narrow one, where a line
  /// holds few words and each one left over leaves a gap. The spaces stop
  /// giving at a fifth of an em, the least that typesetters leave between
  /// two words, with what [maxTracking] takes counted in.
  double get maxWordSpacing => _maxWordSpacing ?? level.wordSpacing;

  /// Whether a line may end after the hyphen of a compound ("well-known").
  ///
  /// Turn it off when words are swapped for `EvenEdgeWidgetSpan`s: a widget
  /// cannot be split over two lines, so a compound that was would jump.
  final bool breakCompounds;

  /// How deep the ragged edge may run, as a share of the width (above 0, up
  /// to 0.5). Lines then keep to the full width and fill it first: a line
  /// gives a word to the next only where the break reads better for it, and
  /// then ends within this much of the edge. Further in costs dearly, and is
  /// left for what matters most, such as a last line of one word.
  ///
  /// Null lets the lines of a paragraph settle on a narrower width of their
  /// own. That evens them out, but in a narrow column it can leave the edge
  /// bare. A fifth to a seventh of the width is what a typesetter allows.
  ///
  /// With [EvenEdgeLevel.calm] only.
  final double? ragDepth;

  @override
  bool operator ==(Object other) =>
      other is EvenEdgeOptions &&
      other.enabled == enabled &&
      other.level == level &&
      other.maxTracking == maxTracking &&
      other.maxWordSpacing == maxWordSpacing &&
      other.breakCompounds == breakCompounds &&
      other.ragDepth == ragDepth;

  @override
  int get hashCode => Object.hash(
    enabled,
    level,
    maxTracking,
    maxWordSpacing,
    breakCompounds,
    ragDepth,
  );
}
