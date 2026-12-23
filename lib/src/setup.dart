import 'package:flutter/widgets.dart';

import 'layout.dart';
import 'options.dart';
import 'source.dart';

/// What was last shown, for text that is still being written.
class Shown {
  EvenEdgeLayout? layout;
}

/// Everything the layout depends on besides the width.
class Setup {
  Setup({
    required this.span,
    required this.style,
    required this.options,
    required this.pinned,
    required this.textScaler,
    required this.locale,
    required this.maxLines,
    required this.strutStyle,
    required this.textHeightBehavior,
    required this.textDirection,
    required this.shown,
  });

  /// Whether lines can be pinned in text set this way. Elsewhere the room a
  /// line is given up to its break would show.
  static bool suits(TextDirection direction, TextAlign align) =>
      direction == TextDirection.ltr &&
      (align == TextAlign.left || align == TextAlign.start);

  final InlineSpan span;
  final TextStyle style;
  final EvenEdgeOptions options;

  /// Whether lines may be pinned at all, even when they are Flutter's own.
  final bool pinned;
  final TextScaler textScaler;
  final Locale? locale;
  final int? maxLines;
  final StrutStyle? strutStyle;
  final TextHeightBehavior? textHeightBehavior;
  final TextDirection textDirection;
  final Shown shown;

  /// The span to draw at [maxWidth], and to go on from next time if it is
  /// [drawn].
  InlineSpan at(
    double maxWidth,
    List<PlaceholderDimensions> widgets, {
    bool drawn = false,
  }) {
    if (!pinned || !maxWidth.isFinite) return span;
    if (!options.enabled && !holdsStandIn(span)) return span;
    EvenEdgeLayout lay(EvenEdgeOptions options) => EvenEdgeLayout.of(
      TextSpan(style: style, children: [span]),
      maxWidth: maxWidth,
      options: options,
      textScaler: textScaler,
      locale: locale,
      placeholderDimensions: widgets.isEmpty ? null : widgets,
      before: shown.layout,
    );
    var layout = lay(options);
    if (drawn) shown.layout = layout;
    // Cut short, the last line shown is not the last line.
    if (maxLines case final max? when layout.lines.length > max) {
      if (layout.isEven) layout = lay(EvenEdgeOptions.off);
      if (layout.lines.length > max) return span;
    }
    return layout.span;
  }

  /// How wide the inline widgets are taken to be when they measure [widgets].
  Map<int, double> widths(List<PlaceholderDimensions> widgets) => Source.of(
    TextSpan(style: style, children: [span]),
    textScaler: textScaler,
    placeholderDimensions: widgets,
  ).widgets;

  /// The text as it would be drawn, for the sizes asked for before layout.
  T measure<T>(
    double maxWidth,
    List<PlaceholderDimensions> widgets,
    T Function(TextPainter painter) read,
  ) {
    final plain = Setup(
      span: asWords(span),
      style: style,
      options: options,
      pinned: pinned,
      textScaler: textScaler,
      locale: locale,
      maxLines: maxLines,
      strutStyle: strutStyle,
      textHeightBehavior: textHeightBehavior,
      textDirection: textDirection,
      shown: shown,
    ).at(maxWidth, widgets);
    final painter = TextPainter(
      text: TextSpan(style: style, children: [plain]),
      textDirection: textDirection,
      textScaler: textScaler,
      locale: locale,
      maxLines: maxLines,
      strutStyle: strutStyle,
      textHeightBehavior: textHeightBehavior,
    );
    final sizes = <PlaceholderDimensions>[];
    plain.visitChildren((child) {
      if (child is PlaceholderSpan) {
        sizes.add(
          widgets.elementAtOrNull(sizes.length) ??
              const PlaceholderDimensions(
                size: Size.zero,
                alignment: PlaceholderAlignment.bottom,
              ),
        );
      }
      return true;
    });
    if (sizes.isNotEmpty) painter.setPlaceholderDimensions(sizes);
    painter.layout(maxWidth: maxWidth);
    final result = read(painter);
    painter.dispose();
    return result;
  }
}
