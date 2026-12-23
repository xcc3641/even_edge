# even_edge

Left-aligned English text with an even right edge.

<img src="doc/compare.png" width="720" alt="The same four paragraphs as plain Text, with eight uneven lines marked, and as EvenEdgeText, with none">

```dart
EvenEdgeText(
  'The night ferry carries more bread than people. …',
  style: TextStyle(fontSize: 18, height: 1.5),
)
```

`Text` fills each line and moves on, so some lines stop well short and a paragraph can end on a single word. `EvenEdgeText` looks at the whole paragraph, picks better places to break, and nudges letter and word spacing a little to get there. It never changes, adds or hyphenates a word. What is copied or read aloud is the original text.

This is a Flutter port of the English, left-aligned part of [Good Rag](https://github.com/jeanxcrj/good-rag) by Jean Chen ([goodrag.design](https://goodrag.design/)), used under the MIT License. The method is hers; see [NOTICE](NOTICE). This package is not affiliated with Good Rag.

## Use

`EvenEdgeText` takes what `Text` takes, and `EvenEdgeText.rich` takes any `InlineSpan`: mixed styles, tap recognizers, a large first letter, or a `WidgetSpan` for an indent.

Put paragraphs that belong together in one `EvenEdgeText`, separated by `\n`, or by `\n\n` for a blank line. They then share one right edge.

```dart
EvenEdgeText(
  text,
  options: EvenEdgeOptions(
    level: EvenEdgeLevel.meticulous,
    maxTracking: 15,     // 1/1000 em, either way, 0 to 20
    maxWordSpacing: 10,  // percent of a space, either way, 0 to 20
  ),
)
```

| Level | Letter spacing | Word spacing | |
| --- | --- | --- | --- |
| `natural` (default) | ±10/1000 em | ±10% | Calm, and rarely splits a phrase |
| `meticulous` | ±20/1000 em | ±20% | The evenest edge, but loose and tight lines start to show |

In narrow columns, about 40 letters to a line, a loose line next to a tight one can show at `natural` too. Lower `maxTracking` there if it bothers you.

### Swap a word for a widget

A plain `WidgetSpan` counts as an unknown box, so swapping a word for one can move the lines. `EvenEdgeWidgetSpan` says which word it stands for, and the lines stay put:

```dart
EvenEdgeWidgetSpan(
  text: TextSpan(text: 'lighthouse'),
  builder: (context, word) => Highlight(child: Text.rich(word)),
)
```

Draw the span the builder is given: it carries the paragraph's style and the line's spacing. Use one word per widget. If hyphenated words can be swapped, set `breakCompounds: false`, because a widget cannot be split over two lines.

### Get the same lines in a painter

```dart
final layout = EvenEdgeLayout.of(span, maxWidth: size.width, options: options);
final painter = TextPainter(text: layout.span, textDirection: TextDirection.ltr)
  ..layout(maxWidth: size.width);
```

The same text gives the same lines, however it is cut into spans and whichever words are swapped for widgets. `layout.lines` says where each line starts and ends, how wide it is and how it is spaced.

Pass the complete style. A widget fills in what is missing from `DefaultTextStyle`, and Material's sets a letter spacing; `EvenEdgeLayout` cannot see that. Pass the same `textScaler` too.

## When it steps aside

The text is laid out as by `Text` when:

- `options` is `EvenEdgeOptions.off`
- it is centered, justified, right-aligned or right-to-left
- it does not fit in `maxLines`, or its width is unbounded
- the reader has set their own letter or word spacing in the system settings

A paragraph falls back on its own when it has a script other than Latin, a word wider than the column, or no arrangement that works.

## Limits

- English only. There is no hyphenation.
- Words joined by an em dash without spaces stay together.
- Two `EvenEdgeText`s do not share an edge.
- Letter spacing switches off ligatures such as “fi” in the lines it touches, as everywhere in Flutter.

## Speed

One 200-word paragraph, laid out again at a new width, default level, on an Apple silicon Mac:

| | Median | 95% |
| --- | --- | --- |
| Web release build (CanvasKit), phone width | 1.5 ms | 1.7 ms |
| Web release build (CanvasKit), tablet width | 1.3 ms | 1.7 ms |

Results are cached, so a rebuild at the same width does no work.

## Example

```sh
cd example && flutter run -d chrome
```

## Tests

`flutter test` compares 605 layouts of 55 paragraphs with what the original returns for the same letter widths: the breaks are the same, and spacing agrees to a millionth. To export them again, with a checkout of Good Rag at 597f4a1:

```sh
node tool/parity/export.mjs <good-rag> > test/fixtures/parity.json
```

`flutter test --platform chrome test/platform_test.dart` checks the lines in a browser.

## License

MIT. Good Rag is © 2026 Jean Chen, MIT; its notice is in [NOTICE](NOTICE).
