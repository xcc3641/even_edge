import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'options.dart';
import 'setup.dart';
import 'widget_span.dart';

/// English text whose lines end where they read best.
///
/// Takes what `Text` takes, except `softWrap` and `textWidthBasis`, and draws it with `Text`. Only where lines end
/// differs, and with levels other than [EvenEdgeLevel.calm] the letter and word
/// spacing too. The words, and what is copied or read aloud, stay the same.
///
/// Newlines separate paragraphs. While text is being written, by adding to the
/// end of it, the lines that are full stay as they are.
///
/// Falls back to plain `Text` layout when [options] are off, the text is not
/// left-aligned left-to-right, it does not fit in [maxLines], its width is
/// unbounded, or the reader has set their own text spacing in the system
/// settings. A paragraph in a script this package does not handle, or whose
/// lines do not come out as planned, falls back by itself.
class EvenEdgeText extends StatefulWidget {
  /// A text in one style, as with [Text.new].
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

  /// A text of many styles, with links or inline widgets, as with [Text.rich].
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

  /// The text. Null for [EvenEdgeText.rich].
  final String? data;

  /// The text as spans. Null unless this is [EvenEdgeText.rich].
  final InlineSpan? textSpan;

  /// How the lines are broken, and what else may change.
  final EvenEdgeOptions options;

  /// As [Text.style].
  final TextStyle? style;

  /// As [Text.strutStyle].
  final StrutStyle? strutStyle;

  /// As [Text.textAlign]. Only text aligned to the left is improved.
  final TextAlign? textAlign;

  /// As [Text.textDirection]. Only left-to-right text is improved.
  final TextDirection? textDirection;

  /// As [Text.locale].
  final Locale? locale;

  /// As [Text.overflow].
  final TextOverflow? overflow;

  /// As [Text.textScaler].
  final TextScaler? textScaler;

  /// As [Text.maxLines]. Text that does not fit is laid out as by [Text].
  final int? maxLines;

  /// As [Text.semanticsLabel].
  final String? semanticsLabel;

  /// As [Text.textHeightBehavior].
  final TextHeightBehavior? textHeightBehavior;

  /// As [Text.selectionColor].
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

class _EvenEdgeTextState extends State<EvenEdgeText> {
  final _shown = Shown();

  // A font that comes in late changes every width.
  void _fontsChanged() => setState(() {});

  @override
  void initState() {
    super.initState();
    PaintingBinding.instance.systemFonts.addListener(_fontsChanged);
  }

  @override
  void dispose() {
    PaintingBinding.instance.systemFonts.removeListener(_fontsChanged);
    super.dispose();
  }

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
        Setup.suits(
          direction,
          textAlign ?? defaults.textAlign ?? TextAlign.start,
        ) &&
        defaults.softWrap &&
        MediaQuery.maybeLetterSpacingOverrideOf(context) == null &&
        MediaQuery.maybeWordSpacingOverrideOf(context) == null;
    return _RagBuilder(
      setup: Setup(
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

  final Setup setup;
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
  _RenderRag(this._setup);

  Setup _setup;
  Setup get setup => _setup;

  set setup(Setup value) {
    _setup = value;
    // Flutter forgets that the parent asked once this builds its child.
    if (_asked) {
      _asked = false;
      markParentNeedsLayout();
    } else {
      markNeedsLayout();
    }
  }

  /// Whether a size was asked for before layout, which makes the parent's own
  /// layout depend on the text.
  bool _asked = false;

  T _measure<T>(double maxWidth, T Function(TextPainter painter) read) {
    _asked = true;
    return setup.measure(maxWidth, _widgets, read);
  }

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
    if (!_alike(widgets, _widgets)) {
      final asked = _widgets;
      _widgets = widgets;
      if (!_sameWidths(setup.widths(asked), setup.widths(widgets))) {
        runLayoutCallback();
        child = this.child!..layout(constraints, parentUsesSize: true);
      }
    }
    size = constraints.constrain(child.size);
  }

  // Read back off the paragraph, a size is a hair off the one it was given,
  // and not the same hair twice.
  static const _hair = 0.01;

  static bool _alike(
    List<PlaceholderDimensions> a,
    List<PlaceholderDimensions> b,
  ) {
    if (a.length != b.length) return false;
    for (final (i, x) in a.indexed) {
      final y = b[i];
      if ((x.size.width - y.size.width).abs() > _hair ||
          (x.size.height - y.size.height).abs() > _hair ||
          x.alignment != y.alignment ||
          x.baseline != y.baseline) {
        return false;
      }
    }
    return true;
  }

  static bool _sameWidths(Map<int, double> a, Map<int, double> b) =>
      a.length == b.length &&
      a.entries.every(
        (e) => ((b[e.key] ?? double.nan) - e.value).abs() <= _hair,
      );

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
      _measure(double.infinity, (p) => p.minIntrinsicWidth);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _measure(double.infinity, (p) => p.maxIntrinsicWidth);

  @override
  double computeMinIntrinsicHeight(double width) =>
      _measure(width, (p) => p.height);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _measure(width, (p) => p.height);

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(_measure(constraints.maxWidth, (p) => p.size));

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => _measure(
    constraints.maxWidth,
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
