/// Evens out the ragged right edge of left-aligned English text.
///
/// Use [EvenRagText] where you would use `Text`, and [EvenRagLayout.of] when
/// you need the same line breaks outside a widget.
library;

export 'src/even_rag_text.dart' show EvenRagText;
export 'src/layout.dart' show EvenRagLayout, EvenRagLine;
export 'src/options.dart' show EvenRagLevel, EvenRagOptions;
export 'src/widget_span.dart' show EvenRagWidgetSpan;
