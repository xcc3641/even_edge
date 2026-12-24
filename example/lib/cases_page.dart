import 'dart:async';

import 'package:even_edge/even_edge.dart';
import 'package:material_ui/material_ui.dart';

import 'cases.dart';
import 'comparison.dart';
import 'controls.dart';
import 'look.dart';
import 'page_frame.dart';
import 'settings.dart';

/// Every kind of text in [cases], as Flutter sets it and as this package does.
class CasesPage extends StatelessWidget {
  const CasesPage(this.settings, {super.key});

  final Settings settings;

  @override
  Widget build(BuildContext context) => PageFrame(
    settings: settings,
    name: 'cases',
    builder: (context, room) {
      final width = settings.widthIn(Comparison.roomOn(room));
      final beside = Comparison.isBeside(room);
      return [
        const PageTitle('More kinds of text'),
        Choice(
          value: settings.group,
          all: {for (final group in cases.keys) group: group},
          pick: (v) => settings.set(() => settings.group = v),
        ),
        const SizedBox(height: 28),
        for (final c in cases[settings.group]!) ...[
          Text(
            c.plain ? '${c.name} (left as it is)' : c.name,
            style: const TextStyle(fontSize: 15),
          ),
          const SizedBox(height: 10),
          if (beside)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _text(context, c, width, null),
                const SizedBox(width: 40),
                _text(context, c, width, settings.options),
              ],
            )
          else ...[
            _text(context, c, width, null),
            const SizedBox(height: 12),
            _text(context, c, width, settings.options),
          ],
          const SizedBox(height: 36),
        ],
        if (settings.group == cases.keys.first) _Writing(settings, width),
        Align(
          alignment: Alignment.centerLeft,
          child: LinkText(
            'A page of a story, with words to tap',
            onTap: () => Navigator.pushNamed(context, '/?page=story'),
          ),
        ),
      ];
    },
  );

  Widget _text(
    BuildContext context,
    Case c,
    double width,
    EvenEdgeOptions? options,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        options == null ? 'Text' : 'EvenEdgeText',
        style: TextStyle(fontSize: 13, color: Look.of(context).quiet),
      ),
      const SizedBox(height: 4),
      WidthHandle(
        settings: settings,
        textWidth: c.width ?? width,
        child: EvenEdgeText.rich(
          c.build(settings.size),
          style: settings
              .style(Look.of(context).ink)
              .copyWith(height: c.height),
          options: options ?? EvenEdgeOptions.off,
          textAlign: c.align,
          textDirection: c.direction,
          textScaler: TextScaler.linear(c.scale),
          maxLines: c.maxLines,
          overflow: c.maxLines == null ? null : TextOverflow.ellipsis,
        ),
      ),
    ],
  );
}

/// A text that is written while you watch: the lines above stay put.
class _Writing extends StatefulWidget {
  const _Writing(this.settings, this.width);

  final Settings settings;
  final double width;

  @override
  State<_Writing> createState() => _WritingState();
}

class _WritingState extends State<_Writing> {
  static const _text =
      'Once there was a lamp that was afraid of the dark. It did not tell '
      'anyone, because who would believe a lamp? So every evening it took a '
      'deep breath, and it shone, and it shone, and it kept its eyes on the '
      'moon until morning.';

  int _shown = _text.length;
  Timer? _timer;

  void _start() {
    _timer?.cancel();
    setState(() => _shown = 0);
    _timer = Timer.periodic(const Duration(milliseconds: 35), (timer) {
      setState(() => _shown++);
      if (_shown == _text.length) timer.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 36),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text('Text that is still coming in'),
            const SizedBox(width: 8),
            LinkText('Play', onTap: _start),
          ],
        ),
        SizedBox(
          width: widget.width,
          height: widget.settings.size * 1.5 * 8,
          child: EvenEdgeText(
            _text.substring(0, _shown),
            style: widget.settings.style(Look.of(context).ink),
            options: widget.settings.options,
          ),
        ),
      ],
    ),
  );
}
