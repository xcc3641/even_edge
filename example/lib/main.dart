import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:material_ui/material_ui.dart';

import 'bench.dart';
import 'cases_page.dart';
import 'comparison.dart';
import 'demo_page.dart';
import 'look.dart';
import 'page_frame.dart';
import 'settings.dart';
import 'story_page.dart';

void main() {
  usePathUrlStrategy();
  runApp(const ExampleApp());
}

/// The demo, and behind it three pages for the curious: `?page=cases`,
/// `?page=story` and `?page=bench`.
class ExampleApp extends StatefulWidget {
  const ExampleApp({super.key});

  @override
  State<ExampleApp> createState() => _ExampleAppState();
}

class _ExampleAppState extends State<ExampleApp> {
  late final _settings = Settings(
    Uri.base.queryParameters,
    room: Comparison.roomOn(
      PageFrame.roomIn(MediaQueryData.fromView(View.of(context)).size.width),
    ),
  );

  @override
  void dispose() {
    _settings.dispose();
    super.dispose();
  }

  Route<void> _route(RouteSettings route) {
    final query = Uri.parse(route.name ?? '/').queryParameters;
    return PageRouteBuilder(
      settings: route,
      pageBuilder: (_, _, _) => switch (query['page']) {
        'cases' => CasesPage(_settings),
        'story' => StoryPage(_settings),
        'bench' => BenchPage(level: _settings.level),
        _ => DemoPage(_settings),
      },
    );
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'even_edge: better line breaks for English text in Flutter',
    debugShowCheckedModeBanner: false,
    theme: Look.light.theme,
    darkTheme: Look.dark.theme,
    themeMode: switch (Uri.base.queryParameters['theme']) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    },
    onGenerateRoute: _route,
    // One page, not one for every part of the address.
    onGenerateInitialRoutes: (name) => [_route(RouteSettings(name: name))],
  );
}
