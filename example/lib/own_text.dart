import 'package:material_ui/material_ui.dart';

import 'fonts.dart';
import 'look.dart';
import 'settings.dart';

/// Asks for a text of the visitor's own.
Future<void> editText(BuildContext context, Settings settings) =>
    showDialog<void>(context: context, builder: (_) => _OwnText(settings));

class _OwnText extends StatefulWidget {
  const _OwnText(this.settings);

  final Settings settings;

  @override
  State<_OwnText> createState() => _OwnTextState();
}

class _OwnTextState extends State<_OwnText> {
  late final _text = TextEditingController(text: widget.settings.sample)
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.settings.sample.length,
    );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _use(String? text) {
    widget.settings.set(() => widget.settings.text = text);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Dialog(
      backgroundColor: look.page,
      insetPadding: const EdgeInsets.all(20),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: look.line),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: TextField(
                  controller: _text,
                  autofocus: true,
                  minLines: 6,
                  maxLines: 14,
                  style: TextStyle(
                    fontFamily: serif,
                    fontSize: 17,
                    height: 1.5,
                    letterSpacing: 0,
                    color: look.ink,
                  ),
                  cursorColor: look.ink,
                  decoration: InputDecoration(
                    labelText: 'English text',
                    helperText: 'Stays in your browser.',
                    border: const OutlineInputBorder(),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: look.quiet),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (widget.settings.text != null)
                    TextButton(
                      onPressed: () => _use(null),
                      child: const Text('Back to the sample'),
                    ),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () => _use(_text.text),
                    child: const Text('Use this text'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
