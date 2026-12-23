# even_edge

English text that breaks its lines where a careful typesetter would.

<img src="doc/compare.png" width="720" alt="Three paragraphs as plain Text, two of them ending on a single word, and as EvenEdgeText, where none does">

```dart
EvenEdgeText(
  'The piano on platform two had been out of tune since the floods. …',
  style: TextStyle(fontSize: 18, height: 1.5),
)
```

`Text` fills each line and moves on, so some lines stop well short, sentences lose their last word to the next line, and a paragraph can end on a single word. `EvenEdgeText` looks at the whole paragraph and picks better places to break. It leaves the spacing alone and never changes, adds or hyphenates a word. What is copied or read aloud is the original text.

It keeps together what belongs together: “Mr.” and the name, “4” and “p.m.”, “the” and what follows.

The other two levels are a Flutter port of the English, left-aligned part of [Good Rag](https://github.com/jeanxcrj/good-rag) by Jean Chen ([goodrag.design](https://goodrag.design/)), used under the MIT License. The method is hers, and the default level grew out of it; see [NOTICE](NOTICE). This package is not affiliated with Good Rag.

## Use

`EvenEdgeText` takes what `Text` takes, and `EvenEdgeText.rich` takes any `InlineSpan`: mixed styles, tap recognizers, a large first letter, or a `WidgetSpan` for an indent.

Put paragraphs that belong together in one `EvenEdgeText`, separated by `\n`, or by `\n\n` for a blank line.

```dart
EvenEdgeText(
  text,
  options: EvenEdgeOptions(level: EvenEdgeLevel.natural),
)
```

| Level | Letter spacing | Word spacing | |
| --- | --- | --- | --- |
| `calm` (default) | untouched | untouched | Good breaks, a slightly ragged edge. Right for phones |
| `natural` | ±10/1000 em | ±10% | A near straight edge. Loose and tight lines can show in narrow columns |
| `meticulous` | ±20/1000 em | ±20% | The straightest edge, and spacing that shows more |

At `natural` and `meticulous`, paragraphs in one `EvenEdgeText` share one right edge, and `maxTracking` and `maxWordSpacing` set your own limits.

### Text that appears bit by bit

Add to the end of the text and the lines above stay where they are. To have nothing move at all, pass the whole text from the start and give the part that is still to come a transparent colour: colours never change a line.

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

For text that is still being written, pass the last layout as `before`, as the widget does.

Pass the complete style. A widget fills in what is missing from `DefaultTextStyle`, and Material's sets a letter spacing; `EvenEdgeLayout` cannot see that. Pass the same `textScaler` too.

## When it steps aside

The text is laid out as by `Text` when:

- `options` is `EvenEdgeOptions.off`
- it is centered, justified, right-aligned or right-to-left
- it does not fit in `maxLines`, or its width is unbounded
- the reader has set their own letter or word spacing in the system settings

A paragraph falls back on its own when it has a script other than Latin, a word or web address wider than the column, or no arrangement that works.

## Limits

- The rules are for English. Other languages in Latin script work, without rules of their own.
- There is no hyphenation.
- A paragraph can look a little narrower than the one next to it.
- While a column is dragged wider, a word now and then moves back down a line. Plain `Text` never does that.
- At `natural` and `meticulous`, letter spacing switches off ligatures such as “fi” in the lines it touches, as everywhere in Flutter.

## Speed

One 200-word paragraph, laid out again at a new width, default level, on an Apple silicon Mac:

| | Median | 95% |
| --- | --- | --- |
| Web release build (CanvasKit), phone width | 0.7 ms | 0.7 ms |
| Web release build (CanvasKit), tablet width | 0.6 ms | 0.6 ms |

Results are cached, so a rebuild at the same width does no work.

## Example

```sh
cd example && flutter run -d chrome
```

## Tests

`flutter test` lays out every text on the example's Cases page at widths from 260 to 694. It also compares 605 layouts of 55 paragraphs at the original's levels with what it returns for the same letter widths: the breaks are the same, and spacing agrees to a millionth. To export them again, with a checkout of Good Rag at 597f4a1:

```sh
node tool/parity/export.mjs <good-rag> > test/fixtures/parity.json
```

`flutter test --platform chrome test/platform_test.dart` checks the lines in a browser.

## License

MIT. Good Rag is © 2026 Jean Chen, MIT; its notice is in [NOTICE](NOTICE).
