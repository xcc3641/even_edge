import 'dart:math' as math;

import 'package:even_edge/even_edge.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'cases.dart';
import 'fonts.dart';
import 'passages.dart';

/// Everything the controls change. Starts from the address bar and is written
/// back to it, so a view can be linked to: `?width=343&font=sans`.
class Settings extends ChangeNotifier {
  /// [room] is the widest a column can be.
  Settings(Map<String, String> query, {required double room})
    : this._(query, math.min(380, room));

  /// About as many words on a line whatever the screen, so that the sample
  /// shows the same thing on each.
  Settings._(Map<String, String> query, this._usualWidth)
    : _usualSize = (_usualWidth / 21.1 * 2).round() / 2,
      _width = double.tryParse(query['width'] ?? '')?.clamp(minWidth, maxWidth),
      font = const {'sans': sans, 'round': round}[query['font']] ?? serif,
      level =
          EvenEdgeLevel.values.asNameMap()[query['level']] ??
          EvenEdgeLevel.calm,
      group = cases.containsKey(query['group'])
          ? query['group']!
          : cases.keys.first {
    size = (double.tryParse(query['size'] ?? '') ?? _usualSize).clamp(
      minSize,
      maxSize,
    );
    if (font == round) _fetchRound();
  }

  static const minWidth = 200.0, maxWidth = 640.0;
  static const minSize = 12.0, maxSize = 32.0;

  final double _usualSize;
  final double _usualWidth;

  late double size;
  String font;
  EvenEdgeLevel level;

  /// Which cases are shown.
  String group;

  /// A text of the visitor's own.
  String? text;

  double? _width;

  /// How wide the text is set where there is [room] for so much.
  double widthIn(double room) {
    return (_width ?? _usualWidth)
        .clamp(minWidth < room ? minWidth : room, room)
        .roundToDouble();
  }

  void setWidth(double width) {
    _width = width.clamp(minWidth, maxWidth);
    changed();
  }

  void widenBy(double more) => setWidth(_width! + more);

  bool _roundIsHere = false;

  /// Lines measured before the font came are out of date once it has.
  Future<void> _fetchRound() async {
    await askForFont(round);
    if (_roundIsHere) return;
    _roundIsHere = true;
    notifyListeners();
  }

  void set(VoidCallback change) {
    change();
    changed();
  }

  void changed() {
    if (font == round && !_roundIsHere) _fetchRound();
    notifyListeners();
  }

  String get sample => switch (text?.trim()) {
    null || '' => pancake,
    final own => own,
  };

  EvenEdgeOptions get options => EvenEdgeOptions(level: level);

  /// Complete, down to the letter spacing: the text is also measured outside
  /// the widget, where the theme cannot fill in what is missing.
  TextStyle style(Color color) => TextStyle(
    fontFamily: font,
    fontSize: size,
    height: 1.5,
    letterSpacing: 0,
    color: color,
  );

  /// Puts the view in the address bar, leaving out what is as it was.
  void keepInAddress(String? page) {
    final query = {
      'page': ?page,
      if (page == 'cases' && group != cases.keys.first) 'group': group,
      if (_width case final width?) 'width': '${width.round()}',
      if (size != _usualSize) 'size': '${size.round()}',
      if (font != serif) 'font': font == sans ? 'sans' : 'round',
      if (level != EvenEdgeLevel.calm) 'level': level.name,
      'theme': ?Uri.base.queryParameters['theme'],
    };
    SystemNavigator.routeInformationUpdated(
      uri: Uri(path: '/', queryParameters: query.isEmpty ? null : query),
      replace: true,
    );
  }
}
