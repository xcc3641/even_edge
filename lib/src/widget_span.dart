import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A widget standing in for a word, on the same line and in the same room as
/// the word itself.
///
/// Swap a `TextSpan` for one of these to highlight a word, say, and no line
/// moves: the breaks are worked out from [text], and the widget takes exactly
/// the width [text] would have taken.
///
/// [text] should be one word. A widget cannot be split over two lines, so set
/// [EvenEdgeOptions.breakCompounds] to false where hyphenated words are
/// swapped.
class EvenEdgeWidgetSpan extends WidgetSpan {
  /// Puts what [builder] makes where [text] would be.
  EvenEdgeWidgetSpan({required this.text, required this.builder, super.style})
    : super(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: StandIn(text: text, builder: builder),
      );

  /// The word the widget stands for, styled as it would be in the paragraph.
  final TextSpan text;

  /// Builds the widget around the word. The span it is given carries the
  /// paragraph's style and its line's letter spacing: draw that one.
  final Widget Function(BuildContext context, TextSpan text) builder;
}

/// The widget of an [EvenEdgeWidgetSpan].
class StandIn extends StatelessWidget {
  const StandIn({super.key, required this.text, required this.builder});

  final TextSpan text;
  final Widget Function(BuildContext context, TextSpan text) builder;

  // Flutter scales inline widgets as a whole with the text around them. Text
  // inside one would be scaled a second time.
  @override
  Widget build(BuildContext context) => MediaQuery.withNoTextScaling(
    child: Builder(builder: (context) => builder(context, text)),
  );
}

/// Draws [child] at its own size but takes up [width].
class FixedAdvance extends SingleChildRenderObjectWidget {
  const FixedAdvance({super.key, required this.width, super.child});

  final double width;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderFixedAdvance(width);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderObject renderObject,
  ) => (renderObject as _RenderFixedAdvance).width = width;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DoubleProperty('width', width));
  }
}

class _RenderFixedAdvance extends RenderProxyBox {
  _RenderFixedAdvance(this._width);

  double _width;
  set width(double value) {
    if (value == _width) return;
    _width = value;
    markNeedsLayout();
  }

  @override
  double computeMinIntrinsicWidth(double height) => _width;

  @override
  double computeMaxIntrinsicWidth(double height) => _width;

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      Size(_width, child?.getDryLayout(const BoxConstraints()).height ?? 0);

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => child?.getDryBaseline(const BoxConstraints(), baseline);

  @override
  void performLayout() {
    child?.layout(const BoxConstraints(), parentUsesSize: true);
    size = Size(_width, child?.size.height ?? 0);
  }
}
