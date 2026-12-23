import 'package:even_edge/even_edge.dart';
import 'package:flutter/material.dart';

import 'cases.dart';

const serif = 'PT Serif';
const sans = 'Roboto';
const round = 'Varela Round';

enum Show { compare, cases, story }

const ink = Color(0xff1c1c1e);
const quiet = Color(0xff77777c);
const hairline = Color(0xffe2e2e5);
const mark = Color(0xffe5484d);

/// Everything the controls change. Starts from the address bar, so a view can
/// be linked to: `?page=cases&group=Sizes&width=343&font=round`.
class Settings extends ChangeNotifier {
  Settings(Map<String, String> query)
    : view = Show.values.asNameMap()[query['page']] ?? Show.compare,
      group = query['group'] ?? cases.keys.first,
      font = const {'sans': sans, 'round': round}[query['font']] ?? serif,
      _width = double.tryParse(query['width'] ?? '') ?? 343,
      size = double.tryParse(query['size'] ?? '') ?? 18,
      level =
          EvenEdgeLevel.values.asNameMap()[query['level']] ??
          EvenEdgeLevel.calm,
      marks = query['marks'] == '1',
      even = query['even'] != '0' {
    tracking = double.tryParse(query['track'] ?? '') ?? level.tracking;
    wordSpacing = double.tryParse(query['space'] ?? '') ?? level.wordSpacing;
  }

  static const minWidth = 200.0, maxWidth = 720.0;

  Show view;

  /// Which cases are shown.
  String group;
  String font;
  double size;
  EvenEdgeLevel level;
  late double tracking;
  late double wordSpacing;

  /// Whether uneven lines are marked.
  bool marks;

  /// Which of the two is shown where there is room for one.
  bool even;

  double _width;
  double get width => _width;

  void set(VoidCallback change) {
    change();
    notifyListeners();
  }

  set width(double value) => set(() {
    _width = value.clamp(minWidth, maxWidth);
  });

  void pick(EvenEdgeLevel value) => set(() {
    level = value;
    tracking = value.tracking;
    wordSpacing = value.wordSpacing;
  });

  /// Complete, down to the letter spacing: the text is also measured outside
  /// the widget, where the theme cannot fill in what is missing.
  TextStyle get style => TextStyle(
    fontFamily: font,
    fontSize: size,
    height: 1.5,
    letterSpacing: 0,
    color: ink,
  );

  EvenEdgeOptions get options => EvenEdgeOptions(
    level: level,
    maxTracking: tracking,
    maxWordSpacing: wordSpacing,
  );
}
