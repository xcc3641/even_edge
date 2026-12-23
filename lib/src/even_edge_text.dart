import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'layout.dart';
import 'options.dart';
import 'source.dart';
import 'widget_span.dart';

/// Left-aligned English text with an even right edge.
///
/// Takes what `Text` takes and draws it with `Text`. Only where lines end, and
/// the letter and word spacing that gets them there, differ. The words, and
/// what is copied or read aloud, stay the same.
///
/// Newlines separate paragraphs. Paragraphs in one [EvenEdgeText] share one
/// right edge.
///
/// Falls back to plain `Text` layout when [options] are off, the text is not
/// left-aligned left-to-right, it does not fit in [maxLines], its width is
/// unbounded, or the reader has set their own text spacing in the system
/// settings. A paragraph in a script this package does not handle, or whose
/// lines do not come out as planned, falls back by itself.
class EvenEdgeText extends StatefulWidget {
  const EvenEdgeText(
    String this.data, {
    super.key,
    this.options = const EvenEdgeOptions(),
    this.style,
    this.strutStyle,
    this.textAlign,
    this.textDirection,
    this.locale,
    this.overflow,
    this.textScaler,
    this.maxLines,
    this.semanticsLabel,
    this.textHeightBehavior,
    this.selectionColor,
  }) : textSpan = null;

  const EvenEdgeText.rich(
    InlineSpan this.textSpan, {
    super.key,
    this.options = const EvenEdgeOptions(),
    this.style,
    this.strutStyle,
    this.textAlign,
    this.textDirection,
    this.locale,
    this.overflow,
    this.textScaler,
    this.maxLines,
    this.semanticsLabel,
    this.textHeightBehavior,
    this.selectionColor,
  }) : data = null;

  final String? data;
  final InlineSpan? textSpan;
  final EvenEdgeOptions options;

  final TextStyle? style;
  final StrutStyle? strutStyle;
  final TextAlign? textAlign;
  final TextDirection? textDirection;
  final Locale? locale;
  final TextOverflow? overflow;
  final TextScaler? textScaler;
  final int? maxLines;
  final String? semanticsLabel;
  final TextHeightBehavior? textHeightBehavior;
  final Color? selectionColor;

  Text _text(InlineSpan span) => Text.rich(
    span,
    style: style,
    strutStyle: strutStyle,
    textAlign: textAlign,
    textDirection: textDirection,
    locale: locale,
    overflow: overflow,
    textScaler: textScaler,
    maxLines: maxLines,
    semanticsLabel: semanticsLabel,
    textHeightBehavior: textHeightBehavior,
    selectionColor: selectionColor,
  );

  @override
  State<EvenEdgeText> createState() => _EvenEdgeTextState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(StringProperty('data', data ?? textSpan!.toPlainText()));
    style?.debugFillProperties(properties);
  }
}

/// What was last shown, for text that is still being written.
class _Shown {
  EvenEdgeLayout? layout;
}

class _EvenEdgeTextState extends State<EvenEdgeText> {
  final _shown = _Shown();

  @override
  Widget build(BuildContext context) {
    final EvenEdgeText(
      :data,
      :textSpan,
      :options,
      :style,
      :strutStyle,
      :textAlign,
      :textDirection,
      :locale,
      :textScaler,
      :maxLines,
      :textHeightBehavior,
    ) = widget;
    final defaults = DefaultTextStyle.of(context);
    var look = style;
    if (look == null || look.inherit) look = defaults.style.merge(look);
    if (MediaQuery.boldTextOf(context)) {
      look = look.merge(const TextStyle(fontWeight: FontWeight.bold));
    }
    final direction = textDirection ?? Directionality.of(context);
    final fits =
        direction == TextDirection.ltr &&
        switch (textAlign ?? defaults.textAlign ?? TextAlign.start) {
          TextAlign.left || TextAlign.start => true,
          _ => false,
        } &&
        defaults.softWrap &&
        MediaQuery.maybeLetterSpacingOverrideOf(context) == null &&
        MediaQuery.maybeWordSpacingOverrideOf(context) == null;
    return _RagBuilder(
      setup: _Setup(
        span: textSpan ?? TextSpan(text: data),
        style: look,
        options: fits ? options : EvenEdgeOptions.off,
        pinned: fits,
        textScaler: textScaler ?? MediaQuery.textScalerOf(context),
        locale: locale ?? Localizations.maybeLocaleOf(context),
        maxLines: maxLines ?? defaults.maxLines,
        strutStyle: strutStyle,
        textHeightBehavior:
            textHeightBehavior ??
            defaults.textHeightBehavior ??
            DefaultTextHeightBehavior.maybeOf(context),
        textDirection: direction,
        shown: _shown,
      ),
      draw: widget._text,
    );
  }
}

/// Everything the layout depends on besides the width.
class _Setup {
  _Setup({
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
  final _Shown shown;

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
    final plain = _Setup(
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

/// The room there is, and the inline widgets as last laid out, stand-ins left
/// out.
@immutable
class _Room {
  const _Room(this.constraints, this.widgets);

  final BoxConstraints constraints;
  final List<PlaceholderDimensions> widgets;

  @override
  bool operator ==(Object other) =>
      other is _Room &&
      other.constraints == constraints &&
      listEquals(other.widgets, widgets);

  @override
  int get hashCode => Object.hash(constraints, Object.hashAll(widgets));
}

/// Builds the text once its width is known, like a `LayoutBuilder` that also
/// knows how wide the inline widgets are and can answer intrinsic sizes.
class _RagBuilder extends AbstractLayoutBuilder<_Room> {
  const _RagBuilder({required this.setup, required this.draw});

  final _Setup setup;
  final Text Function(InlineSpan span) draw;

  @override
  Widget Function(BuildContext context, _Room room) get builder =>
      (_, room) =>
          draw(setup.at(room.constraints.maxWidth, room.widgets, drawn: true));

  @override
  _RenderRag createRenderObject(BuildContext context) => _RenderRag(setup);

  @override
  void updateRenderObject(BuildContext context, _RenderRag renderObject) {
    renderObject.setup = setup;
  }
}

class _RenderRag extends RenderBox
    with
        RenderObjectWithChildMixin<RenderBox>,
        RenderObjectWithLayoutCallbackMixin,
        RenderAbstractLayoutBuilderMixin<_Room, RenderBox> {
  _RenderRag(this.setup);

  /// A new setup always comes with a rebuild, which marks this for layout.
  _Setup setup;

  List<PlaceholderDimensions> _widgets = const [];

  @override
  _Room get layoutInfo => _Room(constraints, _widgets);

  @override
  void performLayout() {
    runLayoutCallback();
    var child = this.child!..layout(constraints, parentUsesSize: true);
    // Inline widgets are laid out with the text. When they turn out another
    // size than the lines were worked out for, once more with that size.
    final widgets = _readWidgets(child);
    if (!listEquals(widgets, _widgets)) {
      final asked = _widgets;
      _widgets = widgets;
      if (!mapEquals(setup.widths(asked), setup.widths(widgets))) {
        runLayoutCallback();
        child = this.child!..layout(constraints, parentUsesSize: true);
      }
    }
    size = constraints.constrain(child.size);
  }

  List<PlaceholderDimensions> _readWidgets(RenderBox child) {
    RenderParagraph? paragraph;
    void visit(RenderObject node) {
      if (paragraph != null) return;
      if (node is RenderParagraph) {
        paragraph = node;
      } else {
        node.visitChildren(visit);
      }
    }

    visit(child);
    final sizes = <PlaceholderDimensions>[];
    // The widgets' own sizes are the paragraph's business. The room it gave
    // them is not.
    var offset = 0;
    paragraph?.text.visitChildren((span) {
      if (span is TextSpan) {
        offset += span.text?.length ?? 0;
      } else if (span is WidgetSpan) {
        final at = offset++;
        if (span is EvenEdgeWidgetSpan || span.child is FixedAdvance) {
          return true;
        }
        final box = paragraph!
            .getBoxesForSelection(
              TextSelection(baseOffset: at, extentOffset: at + 1),
            )
            .firstOrNull;
        final size = box?.toRect().size ?? Size.zero;
        sizes.add(
          PlaceholderDimensions(
            size: size,
            alignment: span.alignment,
            baseline: span.baseline,
            baselineOffset: size.height,
          ),
        );
      }
      return true;
    });
    return sizes;
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      setup.measure(double.infinity, _widgets, (p) => p.minIntrinsicWidth);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      setup.measure(double.infinity, _widgets, (p) => p.maxIntrinsicWidth);

  @override
  double computeMinIntrinsicHeight(double width) =>
      setup.measure(width, _widgets, (p) => p.height);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      setup.measure(width, _widgets, (p) => p.height);

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.constrain(
    setup.measure(constraints.maxWidth, _widgets, (p) => p.size),
  );

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => setup.measure(
    constraints.maxWidth,
    _widgets,
    // As `RenderParagraph` does, whichever is asked for.
    (p) => p.computeDistanceToActualBaseline(TextBaseline.alphabetic),
  );

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      child?.getDistanceToActualBaseline(baseline);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      child?.hitTest(result, position: position) ?? false;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child case final child?) context.paintChild(child, offset);
  }
}
