import 'package:even_edge/even_edge.dart';
import 'package:flutter/material.dart';

import 'bench.dart';
import 'cases.dart';
import 'cases_page.dart';
import 'compare_page.dart';
import 'settings.dart';
import 'story_page.dart';

void main() {
  final query = Uri.base.queryParameters;
  runApp(
    query['page'] == 'bench'
        ? BenchApp(level: Settings(query).level)
        : ExampleApp(query),
  );
}

class ExampleApp extends StatefulWidget {
  const ExampleApp(this.query, {super.key});

  final Map<String, String> query;

  @override
  State<ExampleApp> createState() => _ExampleAppState();
}

class _ExampleAppState extends State<ExampleApp> {
  late final settings = Settings(widget.query);

  @override
  void dispose() {
    settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'even_edge',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      fontFamily: sans,
      colorScheme: ColorScheme.fromSeed(
        seedColor: ink,
        primary: ink,
        secondaryContainer: const Color(0xffececef),
        onSecondaryContainer: ink,
      ),
      scaffoldBackgroundColor: Colors.white,
      sliderTheme: const SliderThemeData(
        trackHeight: 2,
        showValueIndicator: ShowValueIndicator.never,
        overlayShape: RoundSliderOverlayShape(overlayRadius: 16),
        thumbShape: RoundSliderThumbShape(enabledThumbRadius: 7),
      ),
    ),
    home: Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: settings,
          builder: (context, _) {
            final page = SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 32, 0, 48),
              child: switch (settings.view) {
                Show.compare => ComparePage(settings),
                Show.cases => CasesPage(settings),
                Show.story => StoryPage(settings),
              },
            );
            // Only the text, for pictures of it.
            if (widget.query['controls'] == '0') return page;
            return LayoutBuilder(
              builder: (context, constraints) => constraints.maxWidth >= 900
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: page),
                        const VerticalDivider(width: 1, color: hairline),
                        SizedBox(width: 280, child: Controls(settings)),
                      ],
                    )
                  : Column(
                      children: [
                        Expanded(child: page),
                        const Divider(height: 1, color: hairline),
                        SizedBox(
                          height: constraints.maxHeight * 0.42,
                          child: Controls(settings),
                        ),
                      ],
                    ),
            );
          },
        ),
      ),
    ),
  );
}

class Controls extends StatelessWidget {
  const Controls(this.settings, {super.key});

  final Settings settings;

  @override
  Widget build(BuildContext context) {
    final s = settings;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _choice(s.view, {
          Show.compare: 'Compare',
          Show.cases: 'Cases',
          Show.story: 'Story',
        }, (v) => s.set(() => s.view = v)),
        if (s.view == Show.cases) ...[
          const SizedBox(height: 12),
          _choice(s.group, {
            for (final group in cases.keys) group: group,
          }, (v) => s.set(() => s.group = v)),
        ],
        const SizedBox(height: 12),
        _choice(s.font, {
          serif: 'Serif',
          sans: 'Sans',
          round: 'Round',
        }, (v) => s.set(() => s.font = v)),
        const SizedBox(height: 12),
        _choice(s.level, {
          EvenEdgeLevel.calm: 'Calm',
          EvenEdgeLevel.natural: 'Natural',
          EvenEdgeLevel.meticulous: 'Meticulous',
        }, s.pick),
        const SizedBox(height: 20),
        _slider(
          'Column',
          '${s.width.round()}',
          s.width,
          Settings.minWidth,
          Settings.maxWidth,
          (v) => s.width = v,
        ),
        _slider(
          'Text size',
          '${s.size.round()}',
          s.size,
          12,
          32,
          (v) => s.set(() => s.size = v.roundToDouble()),
        ),
        // Calm never touches spacing.
        if (s.level != EvenEdgeLevel.calm) ...[
          _slider(
            'Letter spacing, at most',
            '±${s.tracking.round()}/1000 em',
            s.tracking,
            0,
            20,
            (v) => s.set(() => s.tracking = v.roundToDouble()),
          ),
          _slider(
            'Word spacing, at most',
            '±${s.wordSpacing.round()}%',
            s.wordSpacing,
            0,
            20,
            (v) => s.set(() => s.wordSpacing = v.roundToDouble()),
          ),
        ],
        const SizedBox(height: 8),
        _switch('even_edge', s.even, (v) => s.set(() => s.even = v)),
        if (s.view == Show.compare)
          _switch(
            'Mark uneven lines',
            s.marks,
            (v) => s.set(() => s.marks = v),
          ),
      ],
    );
  }

  Widget _choice<T>(T value, Map<T, String> all, ValueChanged<T> pick) =>
      SegmentedButton<T>(
        showSelectedIcon: false,
        style: const ButtonStyle(
          padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 4)),
          textStyle: WidgetStatePropertyAll(
            TextStyle(fontFamily: sans, fontSize: 13),
          ),
        ),
        segments: [
          for (final e in all.entries)
            ButtonSegment(value: e.key, label: Text(e.value)),
        ],
        selected: {value},
        onSelectionChanged: (v) => pick(v.single),
      );

  Widget _slider(
    String name,
    String shown,
    double value,
    double min,
    double max,
    ValueChanged<double> change,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(name),
          Text(shown, style: const TextStyle(color: quiet)),
        ],
      ),
      Slider(value: value, min: min, max: max, label: name, onChanged: change),
    ],
  );

  Widget _switch(String name, bool value, ValueChanged<bool> change) =>
      SwitchListTile(
        title: Text(name, style: const TextStyle(fontSize: 14)),
        value: value,
        onChanged: change,
        contentPadding: EdgeInsets.zero,
        dense: true,
      );
}
