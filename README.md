<p align="center">
  <picture>
    <source media="(max-width: 600px) and (prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/xcc3641/even_edge/main/doc/compare-dark-narrow.gif">
    <source media="(max-width: 600px)" srcset="https://raw.githubusercontent.com/xcc3641/even_edge/main/doc/compare-light-narrow.gif">
    <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/xcc3641/even_edge/main/doc/compare-dark-wide.gif">
    <img src="https://raw.githubusercontent.com/xcc3641/even_edge/main/doc/compare-light-wide.gif" width="800" alt="One paragraph in a column that changes width. As plain Text, some words are always left stranded. As EvenEdgeText, none is.">
  </picture>
</p>

<h1 align="center">even_edge</h1>

<p align="center">Better line breaks for English text in Flutter.</p>

<p align="center">
  <b>English</b> · <a href="https://github.com/xcc3641/even_edge/blob/main/README.zh-CN.md">简体中文</a>
</p>

<p align="center">
  <a href="https://pub.dev/packages/even_edge"><img src="https://img.shields.io/pub/v/even_edge.svg" alt="pub package"></a>
  <a href="https://pub.dev/packages/even_edge/score"><img src="https://img.shields.io/pub/points/even_edge" alt="pub points"></a>
  <a href="https://github.com/xcc3641/even_edge/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue.svg" alt="License: MIT"></a>
</p>

**[Try it in your browser][demo]**: drag the column, change the level, paste your own text.

`Text` fills a line and moves on, so words get stranded, cut off from the words they belong with: “The” or “Mr.” at the end of a line, the last word of a sentence at the start of the next, one word alone at the end of a paragraph. Those are the marked ones above. `EvenEdgeText` looks at the whole paragraph and picks better places to break. It never changes, adds or hyphenates a word.

## Install

```sh
flutter pub add even_edge
```

## Use

```dart
import 'package:even_edge/even_edge.dart';

EvenEdgeText(
  'The piano on platform two had been out of tune since the floods. …',
  style: TextStyle(fontSize: 18, height: 1.5),
)
```

It takes the same parameters as `Text`, except `softWrap` and `textWidthBasis`. For mixed styles, links and inline widgets there is `EvenEdgeText.rich`. Put paragraphs that belong together in one widget, separated by `\n`.

## Three levels

<p>
  <picture>
    <source media="(max-width: 600px) and (prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/xcc3641/even_edge/main/doc/levels-dark-narrow.png">
    <source media="(max-width: 600px)" srcset="https://raw.githubusercontent.com/xcc3641/even_edge/main/doc/levels-light-narrow.png">
    <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/xcc3641/even_edge/main/doc/levels-dark-wide.png">
    <img src="https://raw.githubusercontent.com/xcc3641/even_edge/main/doc/levels-light-wide.png" width="860" alt="The same paragraph at the three levels. The line on the right is the edge of the column: the text follows it more closely from calm to meticulous, and the spacing changes more.">
  </picture>
</p>

| Level | Changes | Choose it for |
| --- | --- | --- |
| `calm` (default) | Line breaks only | Phones, narrow columns, most text |
| `natural` | Spacing too, a little | Wider columns, for a straighter edge |
| `meticulous` | Spacing too, twice as much | The straightest edge, if you accept that the spacing shows |

`calm` leaves the fewest words stranded. The other two give up some of that for the edge.

```dart
EvenEdgeText(
  text,
  options: EvenEdgeOptions(level: EvenEdgeLevel.natural),
)
```

## A fuller edge in a narrow column

To even out a paragraph, `calm` may set all its lines a little narrower than the column. In a narrow column, with thirty-odd characters to a line, that can leave the right side looking bare. Give it a rag depth and the lines keep to the full width and fill it first. A line gives a word to the next only where the break reads better for it, and then ends within that share of the width:

```dart
EvenEdgeText(
  text,
  options: EvenEdgeOptions(ragDepth: 0.2),
)
```

A line still ends further in when that saves the paragraph from a last line of one word, but the further in, the dearer: room that has to be left is shared out over the lines, and no line is emptied to fill the rest. A fifth to a seventh of the width is what a typesetter allows. It works with `calm` only.

`calm` can also draw a line in, a little, when that lets the line take one more word: its word spaces, its letters, or both. Nothing is ever let out, the spaces stop giving at a fifth of an em, and the other lines stay as they are:

```dart
EvenEdgeText(
  text,
  options: EvenEdgeOptions(
    ragDepth: 0.2,
    maxWordSpacing: 20,
    maxTracking: 10,
  ),
)
```

`maxWordSpacing` is in percent of a space and `maxTracking` in 1/1000 em. With these, in a column of 35 characters, fewer lines fall well short of the edge than in plain `Text`, with fewer than half as many words stranded.

## When it steps aside

You get the lines of plain `Text` when:

- the text is centered, justified, right-aligned or right-to-left
- it does not fit in `maxLines`, or its width is unbounded
- the reader has set their own letter or word spacing in the system settings
- `options` is `EvenEdgeOptions.off`

If only one paragraph has a script other than Latin, or a word wider than the column, only that paragraph falls back.

## Limits

- The rules are for English. Other languages in Latin script work, without rules of their own.
- It improves most widths, not every one. A word can still be left stranded, now and then one that `Text` would not strand.
- There is no hyphenation.
- While a column is dragged wider, a word now and then moves back down a line. Plain `Text` never does that.

## Speed

Laying out 200 words at a new width takes about 1 ms in Chrome on an Apple silicon Mac. A rebuild at the same width does no work.

## More

[Guide](https://github.com/xcc3641/even_edge/blob/main/doc/guide.md): text that appears bit by bit, swapping a word for a widget, the same lines in your own painter, tests

## Credits

`natural` and `meticulous` are a Flutter port of the English, left-aligned part of [Good Rag](https://github.com/jeanxcrj/good-rag) by Jean Chen ([goodrag.design](https://goodrag.design/)), used under the MIT License. The method is Jean Chen’s, and the default level grew out of it. This package is not affiliated with Good Rag.

## License

MIT. Good Rag is © 2026 Jean Chen, MIT; its notice is in [NOTICE](https://github.com/xcc3641/even_edge/blob/main/NOTICE).

[demo]: https://xcc3641.github.io/even_edge/
