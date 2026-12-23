/// Evens out the ragged right edge of left-aligned English text.
///
/// Use [EvenEdgeText] where you would use `Text`, and [EvenEdgeLayout.of] when
/// you need the same line breaks outside a widget.
library;

export 'src/even_edge_text.dart' show EvenEdgeText;
export 'src/layout.dart' show EvenEdgeLayout, EvenEdgeLine;
export 'src/options.dart' show EvenEdgeLevel, EvenEdgeOptions;
export 'src/widget_span.dart' show EvenEdgeWidgetSpan;
