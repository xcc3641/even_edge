import 'package:flutter/services.dart';

const serif = 'PT Serif';
const sans = 'Roboto';
const round = 'Varela Round';

/// The faces the first screen can do without. They come when asked for, and
/// the text is laid out again when they do.
const _late = {
  serif: ['PT_Serif-Web-Italic'],
  sans: ['Roboto-Italic'],
  round: ['VarelaRound-Regular'],
};
final _asked = <String, Future<void>>{};

/// Done when the face is there.
Future<void> askForFont(String family) => _asked[family] ??= () {
  final loader = FontLoader(family);
  for (final file in _late[family]!) {
    loader.addFont(rootBundle.load('fonts/$file.ttf'));
  }
  return loader.load();
}();
