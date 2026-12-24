import 'package:material_ui/material_ui.dart';

import 'fonts.dart';

/// The colours of the demo: neutrals, and one accent for what went wrong.
class Look extends ThemeExtension<Look> {
  const Look._({
    required this.brightness,
    required this.page,
    required this.raised,
    required this.ink,
    required this.quiet,
    required this.line,
    required this.accent,
  });

  static const light = Look._(
    brightness: Brightness.light,
    page: Color(0xfffafaf9),
    raised: Color(0xffededeb),
    ink: Color(0xff28282c),
    quiet: Color(0xff6a6a72),
    line: Color(0xffdededc),
    accent: Color(0xffb5442c),
  );

  static const dark = Look._(
    brightness: Brightness.dark,
    page: Color(0xff1a1a1d),
    raised: Color(0xff2e2e33),
    ink: Color(0xffe4e4e7),
    quiet: Color(0xffa0a0a8),
    line: Color(0xff37373d),
    accent: Color(0xfff0927a),
  );

  static Look of(BuildContext context) => Theme.of(context).extension<Look>()!;

  final Brightness brightness;
  final Color page;
  final Color raised;
  final Color ink;
  final Color quiet;
  final Color line;
  final Color accent;

  ThemeData get theme => ThemeData(
    textTheme: const TextTheme(
      bodyMedium: TextStyle(letterSpacing: 0),
      bodyLarge: TextStyle(letterSpacing: 0),
      bodySmall: TextStyle(letterSpacing: 0),
      labelLarge: TextStyle(letterSpacing: 0),
    ),
    fontFamily: sans,
    scaffoldBackgroundColor: page,
    colorScheme: ColorScheme.fromSeed(
      seedColor: ink,
      brightness: brightness,
      primary: ink,
      onPrimary: page,
      surface: page,
      onSurface: ink,
      onSurfaceVariant: quiet,
      secondaryContainer: raised,
      onSecondaryContainer: ink,
      outline: line,
      outlineVariant: line,
    ),
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    splashFactory: NoSplash.splashFactory,
    sliderTheme: SliderThemeData(
      trackHeight: 2,
      activeTrackColor: ink,
      inactiveTrackColor: line,
      thumbColor: ink,
      showValueIndicator: ShowValueIndicator.never,
      overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
    ),
    extensions: [this],
  );

  @override
  Look copyWith() => this;

  @override
  Look lerp(Look? other, double t) => other == null || t < 0.5 ? this : other;
}
