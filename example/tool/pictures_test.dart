// Draws the pictures in the README and the one shown when the demo is shared.
// Run by tool/pictures.sh.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:even_edge/even_edge.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:even_edge_example/comparison.dart';
import 'package:even_edge_example/fonts.dart';
import 'package:even_edge_example/look.dart';
import 'package:even_edge_example/passages.dart';
import 'package:even_edge_example/settings.dart';

/// Where the frames go.
const _frames = String.fromEnvironment('frames');

Settings _set(String text, double width) =>
    Settings({'width': '$width'}, room: 380)..text = text;

void main() {
  setUpAll(() async {
    for (final (family, file) in const [
      (serif, 'PT_Serif-Web-Regular'),
      (sans, 'Roboto-Regular'),
    ]) {
      final bytes = File('fonts/$file.ttf').readAsBytesSync();
      await (FontLoader(
        family,
      )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });

  for (final (name, look) in const [
    ('light', Look.light),
    ('dark', Look.dark),
  ]) {
    // Side by side, and for phones one above the other.
    for (final (shape, beside, page, height) in const [
      ('wide', true, 680.0, 348.0),
      ('narrow', false, 334.0, 672.0),
    ]) {
      testWidgets('moving, $name, $shape', (tester) async {
        // Widths and how long each is shown, in seconds: rests, and what is
        // between them.
        const rests = [262.0, 232.0, 250.0];
        final list = StringBuffer();
        var n = 0;
        Future<void> frame(double width, double seconds) async {
          final file = '$_frames/$name-$shape-${n++}.png';
          await _draw(
            tester,
            file,
            look,
            width: page,
            height: height,
            scale: 2,
            child: Comparison(
              _set(passages.first, width),
              room: page - 48,
              beside: beside,
            ),
          );
          list.write("file '$file'\nduration $seconds\n");
        }

        for (var i = 0; i < rests.length; i++) {
          final from = rests[i], to = rests[(i + 1) % rests.length];
          await frame(from, 1.8);
          final step = to > from ? 1 : -1;
          for (var w = from + step; w != to; w += step) {
            await frame(w, 0.08);
          }
        }
        await frame(rests.first, 0.08);
        File('$_frames/$name-$shape.txt').writeAsStringSync('$list');
      });
    }

    for (final (shape, width) in const [('wide', 1000.0), ('narrow', 345.0)]) {
      testWidgets('levels, $name, $shape', (tester) async {
        final levels = [
          for (final level in EvenEdgeLevel.values) _Level(level, look),
        ];
        await _draw(
          tester,
          '../doc/levels-$name-$shape.png',
          look,
          width: width,
          scale: shape == 'wide' ? 1720 / 1000 : 2,
          child: shape == 'wide'
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: levels,
                )
              : Column(spacing: 24, children: levels),
        );
      });
    }
  }

  testWidgets('for the package page', (tester) async {
    await _draw(
      tester,
      '../doc/screenshot.png',
      Look.light,
      width: 680,
      scale: 2,
      child: Comparison(_set(passages.first, 262), room: 632, beside: true),
    );
  });

  testWidgets('for sharing', (tester) async {
    await _draw(
      tester,
      'web/share.png',
      Look.light,
      width: 912,
      height: 478.8,
      scale: 1200 / 912,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'even_edge',
            style: TextStyle(fontSize: 20, color: Look.light.quiet),
          ),
          const SizedBox(height: 6),
          const Text(
            'Better line breaks for English text in Flutter',
            style: TextStyle(fontFamily: serif, fontSize: 34),
          ),
          const SizedBox(height: 30),
          Comparison(_set(pancake, 380), room: 864),
        ],
      ),
    );
  });
}

/// One text at one level, with a line where the column ends.
class _Level extends StatelessWidget {
  const _Level(this.level, this.look);

  static const _width = 290.0;
  static const _text =
      'Nobody in the village would admit to owning the goat. It ate the '
      'vicar’s hat on Monday, the bus timetable on Tuesday, and by Wednesday '
      'it had started on the bandstand. “Somebody must have let it out,” said '
      'the baker. Everybody looked at somebody else.';

  final EvenEdgeLevel level;
  final Look look;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(level.name, style: TextStyle(fontSize: 16, color: look.quiet)),
      const SizedBox(height: 8),
      DecoratedBox(
        decoration: BoxDecoration(
          border: Border(right: BorderSide(color: look.quiet)),
        ),
        child: Container(
          width: _width + 6,
          padding: const EdgeInsets.only(right: 6),
          child: EvenEdgeText(
            _text,
            style: _set('', _width).style(look.ink),
            options: EvenEdgeOptions(level: level),
          ),
        ),
      ),
    ],
  );
}

Future<void> _draw(
  WidgetTester tester,
  String file,
  Look look, {
  required double width,
  double? height,
  required double scale,
  required Widget child,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, height ?? 2000);
  addTearDown(tester.view.reset);
  final key = GlobalKey();
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: look.theme,
      // Lets the picture be as tall as it likes.
      home: SingleChildScrollView(
        child: RepaintBoundary(
          key: key,
          child: Material(
            color: look.page,
            child: SizedBox(
              width: width,
              height: height,
              child: Padding(padding: const EdgeInsets.all(24), child: child),
            ),
          ),
        ),
      ),
    ),
  );
  final box = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await box.toImage(pixelRatio: scale);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File(file).writeAsBytesSync(bytes!.buffer.asUint8List());
    image.dispose();
  });
}
