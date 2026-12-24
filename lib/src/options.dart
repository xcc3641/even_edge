import 'package:flutter/foundation.dart';

/// How the edge is evened out.
enum EvenEdgeLevel {
  /// With line breaks alone: letters and spaces are never touched. Lines end
  /// where the sentence pauses if they can, and no word is left by itself at
  /// the end. The edge stays a little ragged, but nothing looks worked on, so
  /// this suits narrow columns.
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
  }) : assert(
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
  /// 1/1000 em (0 to 20). Defaults to the level's, and is always 0 with
  /// [EvenEdgeLevel.calm].
  double get maxTracking =>
      level == EvenEdgeLevel.calm ? 0 : _maxTracking ?? level.tracking;

  /// How far a word space may grow or shrink, in percent of a normal space
  /// (0 to 20). Defaults to the level's, and is always 0 with
  /// [EvenEdgeLevel.calm].
  double get maxWordSpacing =>
      level == EvenEdgeLevel.calm ? 0 : _maxWordSpacing ?? level.wordSpacing;

  /// Whether a line may end after the hyphen of a compound ("well-known").
  ///
  /// Turn it off when words are swapped for `EvenEdgeWidgetSpan`s: a widget
  /// cannot be split over two lines, so a compound that was would jump.
  final bool breakCompounds;

  @override
  bool operator ==(Object other) =>
      other is EvenEdgeOptions &&
      other.enabled == enabled &&
      other.level == level &&
      other.maxTracking == maxTracking &&
      other.maxWordSpacing == maxWordSpacing &&
      other.breakCompounds == breakCompounds;

  @override
  int get hashCode =>
      Object.hash(enabled, level, maxTracking, maxWordSpacing, breakCompounds);
}
