import 'package:even_edge/even_edge.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'comparison.dart';
import 'controls.dart';
import 'fonts.dart';
import 'links.dart';
import 'look.dart';
import 'page_frame.dart';
import 'settings.dart';

/// What a visitor sees: one text, before and after, and what can be changed.
class DemoPage extends StatelessWidget {
  const DemoPage(this.settings, {super.key});

  final Settings settings;

  @override
  Widget build(BuildContext context) => PageFrame(
    settings: settings,
    hasOwnControls: true,
    builder: (context, room) {
      final look = Look.of(context);
      final wide = Comparison.isBeside(room);
      return [
        EvenEdgeText(
          'Better line breaks for English text in Flutter',
          style: TextStyle(
            fontFamily: serif,
            fontSize: wide ? 36 : 25,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Marked words are cut off from their phrase.',
          style: TextStyle(fontSize: wide ? 17 : 15, color: look.quiet),
        ),
        SizedBox(height: wide ? 28 : 20),
        if (wide) ...[
          Controls(settings, room: room),
          const SizedBox(height: 32),
        ],
        Comparison(settings, room: room),
        const SizedBox(height: 48),
        const _Install(),
        const SizedBox(height: 40),
        Divider(height: 1, color: look.line),
        const SizedBox(height: 16),
        Transform.translate(
          offset: const Offset(-8, 0),
          child: Wrap(
            children: [
              LinkText('GitHub', onTap: () => openPage(repository)),
              LinkText('pub.dev', onTap: () => openPage(package)),
              LinkText(
                'More kinds of text',
                onTap: () => Navigator.pushNamed(context, '/?page=cases'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Natural and Meticulous are a port of Good Rag by Jean Chen (MIT). '
          'Not affiliated with it.',
          style: TextStyle(fontSize: 13, height: 1.5, color: look.quiet),
        ),
      ];
    },
  );
}

class _Install extends StatefulWidget {
  const _Install();

  @override
  State<_Install> createState() => _InstallState();
}

class _InstallState extends State<_Install> {
  static const _command = 'flutter pub add even_edge';
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(const ClipboardData(text: _command));
    if (mounted) setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
      decoration: BoxDecoration(
        color: look.raised,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Flexible(
            child: SelectionArea(
              child: Text(_command, style: TextStyle(fontSize: 15)),
            ),
          ),
          const SizedBox(width: 8),
          LinkText(_copied ? 'Copied' : 'Copy', onTap: _copy),
        ],
      ),
    );
  }
}
