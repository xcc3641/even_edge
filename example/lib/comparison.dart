import 'package:even_edge/even_edge.dart';
import 'package:material_ui/material_ui.dart';

import 'awkward.dart';
import 'controls.dart';
import 'look.dart';
import 'settings.dart';

/// The same words as Flutter sets them and as this package does, side by side
/// or, where there is no room, one above the other.
class Comparison extends StatelessWidget {
  const Comparison(this.settings, {super.key, required this.room, this.beside});

  static const _gap = 40.0;

  /// The widest a column can be on a page this wide.
  static double roomOn(double page) {
    final beside = (page - _gap) / 2 - WidthHandle.width;
    return beside >= 300 ? beside : page - WidthHandle.width;
  }

  static bool isBeside(double page) => roomOn(page) < page / 2;

  final Settings settings;

  /// The width of the page.
  final double room;

  /// Whether the two are side by side. By default, where there is room.
  final bool? beside;

  @override
  Widget build(BuildContext context) {
    final beside = this.beside ?? isBeside(room);
    final width = settings.widthIn(roomOn(room));
    final before = _Column(settings, width, even: false);
    final after = _Column(settings, width, even: true);
    return beside
        // Half the page each, so that neither moves when the other is dragged.
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: before),
              const SizedBox(width: _gap),
              Expanded(child: after),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [before, const SizedBox(height: 20), after],
          );
  }
}

class _Column extends StatelessWidget {
  const _Column(this.settings, this.width, {required this.even});

  final Settings settings;
  final double width;
  final bool even;

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final style = settings.style(look.ink);
    final options = even ? settings.options : EvenEdgeOptions.off;
    final text = settings.sample.replaceAll(RegExp(r'\n+'), '\n');
    // A little room between paragraphs, by way of a small empty line.
    final said = text.replaceAll('\n', '\n\n');
    final gap = TextStyle(fontSize: settings.size * 0.5);
    TextSpan span(List<TextRange> marked) => TextSpan(
      style: style,
      children: [
        for (final (:start, :end, :mark) in _cut(said, marked))
          TextSpan(
            text: said.substring(start, end),
            style: said[start] == '\n'
                ? gap
                : mark
                ? TextStyle(
                    color: look.accent,
                    backgroundColor: look.accent.withValues(alpha: 0.13),
                  )
                : null,
          ),
      ],
    );
    final layout = EvenEdgeLayout.of(
      span(const []),
      maxWidth: width,
      options: options,
      textScaler: MediaQuery.textScalerOf(context),
    );
    final awkward = awkwardWords(layout);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text.rich(
            TextSpan(
              text: even ? 'EvenEdgeText' : 'Text',
              style: TextStyle(color: look.ink),
              children: [
                TextSpan(
                  text: switch (awkward.length) {
                    0 => '   no stranded words',
                    1 => '   1 stranded word',
                    final n => '   $n stranded words',
                  },
                  style: TextStyle(
                    color: awkward.isEmpty ? look.quiet : look.accent,
                  ),
                ),
              ],
            ),
            style: const TextStyle(fontSize: 14),
          ),
        ),
        const SizedBox(height: 8),
        WidthHandle(
          settings: settings,
          textWidth: width,
          child: SelectionArea(
            // Colours never change a line, so the marks can be part of it.
            child: EvenEdgeText.rich(span(awkward), options: options),
          ),
        ),
      ],
    );
  }

  /// [text] cut up at its empty lines and around the [marked] words.
  static Iterable<({int start, int end, bool mark})> _cut(
    String text,
    List<TextRange> marked,
  ) sync* {
    var at = 0;
    Iterable<({int start, int end, bool mark})> plain(int end) sync* {
      for (final m in RegExp(
        r'\n+|[^\n]+',
      ).allMatches(text.substring(at, end))) {
        yield (start: at + m.start, end: at + m.end, mark: false);
      }
    }

    for (final range in marked) {
      yield* plain(range.start);
      yield (start: range.start, end: range.end, mark: true);
      at = range.end;
    }
    yield* plain(text.length);
  }
}
