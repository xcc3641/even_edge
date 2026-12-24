# Guide

## Text that appears bit by bit

Add to the end of the text and the lines above stay where they are. To have nothing move at all, pass the whole text from the start and give the part that is still to come a transparent colour: colours never change a line.

## Swap a word for a widget

A plain `WidgetSpan` counts as an unknown box, so swapping a word for one can move the lines. `EvenEdgeWidgetSpan` says which word it stands for, and the lines stay put:

```dart
EvenEdgeWidgetSpan(
  text: TextSpan(text: 'lighthouse'),
  builder: (context, word) => Highlight(child: Text.rich(word)),
)
```

Draw the span the builder is given: it carries the paragraph's style and the line's spacing. Use one word per widget. If hyphenated words can be swapped, set `breakCompounds: false`, because a widget cannot be split over two lines.

## Get the same lines in a painter

```dart
final layout = EvenEdgeLayout.of(span, maxWidth: size.width, options: options);
final painter = TextPainter(text: layout.span, textDirection: TextDirection.ltr)
  ..layout(maxWidth: size.width);
```

The same text gives the same lines, however it is cut into spans and whichever words are swapped for widgets. `layout.lines` says where each line starts and ends, how wide it is and how it is spaced.

For text that is still being written, pass the last layout as `before`, as the widget does.

Pass the complete style. A widget fills in what is missing from `DefaultTextStyle`, and Material's sets a letter spacing; `EvenEdgeLayout` cannot see that. Pass the same `textScaler` too.

## What the levels may change

| Level | Letter spacing | Word spacing |
| --- | --- | --- |
| `calm` | untouched | untouched |
| `natural` | ±10/1000 em | ±10% |
| `meticulous` | ±20/1000 em | ±20% |

At `natural` and `meticulous`:

- `maxTracking` and `maxWordSpacing` set your own limits
- paragraphs in one `EvenEdgeText` share one right edge
- letter spacing switches off ligatures such as “fi” in the lines it touches, as everywhere in Flutter
- loose and tight lines can show in narrow columns

At every level, a paragraph can look a little narrower than the one next to it.

## Speed

One 200-word paragraph, laid out again at a new width, default level, in Chrome on an Apple silicon Mac:

| Release build | Median | 95% |
| --- | --- | --- |
| JavaScript | 0.7 ms | 0.7 ms |
| WebAssembly | 1.0 ms | 1.1 ms |

`?page=bench` in the demo runs it on your own device. Results are cached, so a rebuild at the same width does no work.

## Tests

`flutter test` lays out every text on the demo's “More kinds of text” page at widths from 260 to 694. It also compares 605 layouts of 55 paragraphs at `natural` and `meticulous` with what Good Rag returns for the same letter widths: the breaks are the same, and spacing agrees to a millionth. To export them again, with a checkout of Good Rag at 597f4a1:

```sh
node tool/parity/export.mjs <good-rag> > test/fixtures/parity.json
```

`flutter test --platform chrome test/platform_test.dart` checks the lines in a browser.

## The demo

```sh
cd example && flutter run -d chrome
```

`tool/build_demo.sh` builds it for the web address in `pubspec.yaml`, and `tool/demo_url.sh <address>` changes that address there and in both READMEs. `tool/pictures.sh` draws the pictures.
