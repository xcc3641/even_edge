<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/xcc3641/even_edge/main/doc/compare-dark.gif">
    <img src="https://raw.githubusercontent.com/xcc3641/even_edge/main/doc/compare-light.gif" width="800" alt="One paragraph in a column that changes width. As plain Text, some words are always left stranded. As EvenEdgeText, none is.">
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

`Text` fills a line and moves on. Sentences lose their last word to the next line, “Mr.” is parted from the name, and a paragraph ends on a single word. `EvenEdgeText` looks at the whole paragraph and picks better places to break. It never changes, adds or hyphenates a word.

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

It takes what `Text` takes. For mixed styles, links and inline widgets there is `EvenEdgeText.rich`. Put paragraphs that belong together in one widget, separated by `\n`.

## Three levels

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/xcc3641/even_edge/main/doc/levels-dark.png">
  <img src="https://raw.githubusercontent.com/xcc3641/even_edge/main/doc/levels-light.png" width="860" alt="The same paragraph at the three levels. The right edge gets straighter from calm to meticulous, and the spacing changes more.">
</picture>

| Level | Changes | Choose it for |
| --- | --- | --- |
| `calm` (default) | Line breaks only | Phones, narrow columns, most text |
| `natural` | Spacing too, a little | Wider columns that want a straighter edge |
| `meticulous` | Spacing too, twice as much | The straightest edge, where spacing may show |

```dart
EvenEdgeText(
  text,
  options: EvenEdgeOptions(level: EvenEdgeLevel.natural),
)
```

## When it steps aside

You get the lines of plain `Text` when:

- the text is centered, justified, right-aligned or right-to-left
- it does not fit in `maxLines`, or its width is unbounded
- the reader has set their own letter or word spacing in the system settings
- `options` is `EvenEdgeOptions.off`

One paragraph does so on its own when it has a script other than Latin, or a word wider than the column.

## Limits

- The rules are for English. Other languages in Latin script work, without rules of their own.
- It improves most widths, not every one. In some, a word is still left stranded.
- There is no hyphenation.
- While a column is dragged wider, a word now and then moves back down a line. Plain `Text` never does that.

## Speed

Laying out 200 words at a new width takes about 1 ms in Chrome on an Apple silicon Mac. A rebuild at the same width does no work.

## More

- [Guide](https://github.com/xcc3641/even_edge/blob/main/doc/guide.md): text that appears bit by bit, swapping a word for a widget, the same lines in your own painter, tests
- [More kinds of text][demo], linked at the foot of the demo: dialogue, small and large sizes, hard cases

## Credits

`natural` and `meticulous` are a Flutter port of the English, left-aligned part of [Good Rag](https://github.com/jeanxcrj/good-rag) by Jean Chen ([goodrag.design](https://goodrag.design/)), used under the MIT License. The method is Jean Chen’s, and the default level grew out of it. This package is not affiliated with Good Rag.

## License

MIT. Good Rag is © 2026 Jean Chen, MIT; its notice is in [NOTICE](https://github.com/xcc3641/even_edge/blob/main/NOTICE).

[demo]: https://xcc3641.github.io/even_edge/
