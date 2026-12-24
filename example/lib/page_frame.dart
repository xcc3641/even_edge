import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'comparison.dart';
import 'controls.dart';
import 'fonts.dart';
import 'look.dart';
import 'own_text.dart';
import 'settings.dart';

/// A page with the controls at hand: above the text where there is room, along
/// the bottom of a phone.
class PageFrame extends StatefulWidget {
  const PageFrame({
    super.key,
    required this.settings,
    required this.builder,
    this.name,
  });

  final Settings settings;

  /// What `?page=` says. Null for the front page.
  final String? name;

  /// The page itself, given how wide it is.
  final List<Widget> Function(BuildContext context, double room) builder;

  static const _widest = 1000.0;

  static double _sideOf(double window) => window < 600 ? 20 : 40;

  /// How wide a page is in a [window] this wide.
  static double roomIn(double window) =>
      (window - _sideOf(window) * 2).clamp(0, _widest);

  @override
  State<PageFrame> createState() => _PageFrameState();
}

class _PageFrameState extends State<PageFrame> {
  Timer? _still;

  Settings get settings => widget.settings;

  @override
  void initState() {
    super.initState();
    settings.addListener(_changed);
  }

  @override
  void dispose() {
    settings.removeListener(_changed);
    _still?.cancel();
    super.dispose();
  }

  /// Browsers refuse an address that changes all through a drag, so this waits
  /// until the drag rests.
  void _changed() {
    _still?.cancel();
    _still = Timer(const Duration(milliseconds: 300), () {
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? true)) {
        settings.keepInAddress(widget.name);
      }
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListenableBuilder(
        listenable: settings,
        builder: (context, _) => LayoutBuilder(
          builder: (context, constraints) {
            final side = PageFrame._sideOf(constraints.maxWidth);
            final room = PageFrame.roomIn(constraints.maxWidth);
            final wide = Comparison.isBeside(room);
            final page = SingleChildScrollView(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(side, 0, side, 40),
                  child: SizedBox(
                    width: room,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(height: wide ? 48 : 20),
                        ...widget.builder(context, room),
                      ],
                    ),
                  ),
                ),
              ),
            );
            return Column(
              children: [
                Expanded(child: page),
                _Bar(settings, room: room, wide: wide),
              ],
            );
          },
        ),
      ),
    ),
  );
}

class _Bar extends StatelessWidget {
  const _Bar(this.settings, {required this.room, required this.wide});

  final Settings settings;
  final double room;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final width = Dial.width(settings, Comparison.roomOn(room));
    final own = LinkText('Your text', onTap: () => editText(context, settings));
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Look.of(context).line)),
      ),
      child: Center(
        heightFactor: 1,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: SizedBox(
            width: room,
            child: wide
                ? Row(
                    children: [
                      LevelChoice(settings),
                      const SizedBox(width: 24),
                      Expanded(flex: 3, child: width),
                      const SizedBox(width: 20),
                      if (room > 900) ...[
                        Expanded(flex: 2, child: Dial.size(settings)),
                        const SizedBox(width: 20),
                        FontChoice(settings),
                        const SizedBox(width: 8),
                      ],
                      own,
                    ],
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(children: [Expanded(child: LevelChoice(settings))]),
                      Row(
                        children: [
                          Expanded(child: width),
                          const SizedBox(width: 4),
                          own,
                        ],
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// The top of the pages behind the front one.
class PageTitle extends StatelessWidget {
  const PageTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 24),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontFamily: serif, fontSize: 25),
          ),
        ),
        LinkText(
          'Back',
          onTap: () => Navigator.canPop(context)
              ? Navigator.pop(context)
              : Navigator.pushReplacementNamed(context, '/'),
        ),
      ],
    ),
  );
}
