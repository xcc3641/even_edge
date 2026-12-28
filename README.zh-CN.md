<p align="center">
  <picture>
    <source media="(max-width: 600px) and (prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/xcc3641/even_edge/main/doc/compare-dark-narrow.gif">
    <source media="(max-width: 600px)" srcset="https://raw.githubusercontent.com/xcc3641/even_edge/main/doc/compare-light-narrow.gif">
    <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/xcc3641/even_edge/main/doc/compare-dark-wide.gif">
    <img src="https://raw.githubusercontent.com/xcc3641/even_edge/main/doc/compare-light-wide.gif" width="800" alt="同一段英文，栏宽来回变化。用 Text 总有词掉队，用 EvenEdgeText 没有。">
  </picture>
</p>

<h1 align="center">even_edge</h1>

<p align="center">让 Flutter 里的英文段落断行更好看。</p>

<p align="center">
  <a href="https://github.com/xcc3641/even_edge/blob/main/README.md">English</a> · <b>简体中文</b>
</p>

<p align="center">
  <a href="https://pub.dev/packages/even_edge"><img src="https://img.shields.io/pub/v/even_edge.svg" alt="pub 版本"></a>
  <a href="https://pub.dev/packages/even_edge/score"><img src="https://img.shields.io/pub/points/even_edge" alt="pub 评分"></a>
  <a href="https://github.com/xcc3641/even_edge/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue.svg" alt="许可证：MIT"></a>
</p>

**[在浏览器里试试][demo]**：拖栏宽、换档位、贴自己的英文。

`Text` 只管把一行填满再换行，于是有的词和同伴分了家：“The”“Mr.” 孤零零留在行尾，句子的最后一个词掉到下一行行首，段落末行只剩一个词。上图标出来的就是这些词。`EvenEdgeText` 看完整段再决定在哪里换行。它不改字、不加字，也不加连字符。

只处理英文等拉丁字母文字。中文段落会按普通 `Text` 排。

## 安装

```sh
flutter pub add even_edge
```

## 用法

```dart
import 'package:even_edge/even_edge.dart';

EvenEdgeText(
  'The piano on platform two had been out of tune since the floods. …',
  style: TextStyle(fontSize: 18, height: 1.5),
)
```

参数和 `Text` 一样，只少了 `softWrap` 和 `textWidthBasis`。混排样式、链接、行内组件用 `EvenEdgeText.rich`。同一篇的几段放进同一个组件，用 `\n` 隔开。

## 三档怎么选

<p>
  <picture>
    <source media="(max-width: 600px) and (prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/xcc3641/even_edge/main/doc/levels-dark-narrow.png">
    <source media="(max-width: 600px)" srcset="https://raw.githubusercontent.com/xcc3641/even_edge/main/doc/levels-light-narrow.png">
    <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/xcc3641/even_edge/main/doc/levels-dark-wide.png">
    <img src="https://raw.githubusercontent.com/xcc3641/even_edge/main/doc/levels-light-wide.png" width="860" alt="同一段文字的三档效果。右侧的线是栏的边缘。从 calm 到 meticulous，文字越来越贴近它，间距也改得越来越多。">
  </picture>
</p>

| 档位 | 改什么 | 适合 |
| --- | --- | --- |
| `calm`（默认） | 只改换行 | 手机、窄栏、大多数文字 |
| `natural` | 也微调间距 | 栏宽一些，想要右边更齐 |
| `meticulous` | 间距调整再大一倍 | 右边最齐，也能接受看得出来的间距变化 |

`calm` 掉队的词最少。另外两档为了右边更齐，会让出一部分。

```dart
EvenEdgeText(
  text,
  options: EvenEdgeOptions(level: EvenEdgeLevel.natural),
)
```

## 窄栏里让右边更满

为了让一段的各行差不多长，`calm` 可能把整段排得比栏窄一点。栏很窄时（每行三十来个字符），右边会显得空。给它一个参差深度，各行就以整栏宽为准，行尾落在这个比例以内，具体落在哪里看句子怎么读顺：

```dart
EvenEdgeText(
  text,
  options: EvenEdgeOptions(ragDepth: 0.2),
)
```

只有能避免段末单独掉一个词时，行尾才会缩得更多。排版上常用的深度是栏宽的五分之一到七分之一。只对 `calm` 有效。

`calm` 还可以把某一行收紧一点，好让这一行多放下一个词：收词间空格、收字距，或两样一起收。只收不放，空格收到五分之一个字宽就不再收，其他行保持原样：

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

`maxWordSpacing` 的单位是空格宽度的百分比，`maxTracking` 的单位是千分之一个字宽。这样设时，在每行 35 个字符的栏里，明显没排满的行比普通 `Text` 少，掉队的词不到一半。

## 什么时候退回普通排版

遇到这些情况，换行和 `Text` 一样：

- 居中、两端对齐、右对齐，或从右往左的文字
- `maxLines` 放不下，或宽度没有限制
- 读者在系统里设置了自己的字距或词距
- `options` 设为 `EvenEdgeOptions.off`

某一段里有非拉丁文字，或有比栏还宽的词，就只有这一段退回。

## 限制

- 规则是为英文写的。其他拉丁字母语言能用，但没有专门的规则。
- 大多数宽度会变好，不是每个宽度都行。有时仍会有词掉队，偶尔还是 `Text` 里没掉队的词。
- 不支持连字符断词。
- 把栏拖宽时，偶尔有词会退回下一行，普通 `Text` 不会这样。

## 速度

200 个词在新宽度下重排约 1 毫秒（Chrome，Apple 芯片的 Mac）。宽度没变时重建不用重算。

## 更多

[详细指南（英文）](https://github.com/xcc3641/even_edge/blob/main/doc/guide.md)：逐字出现的文字、把词换成组件、在自己的 painter 里用、测试

## 致谢

`natural` 和 `meticulous` 移植自 Jean Chen 的 [Good Rag](https://github.com/jeanxcrj/good-rag)（[goodrag.design](https://goodrag.design/)）里处理英文左对齐文本的部分，按 MIT 许可使用。方法是 Jean Chen 的，默认档也由此发展而来。本包与 Good Rag 没有隶属关系。

## 许可证

MIT。Good Rag © 2026 Jean Chen，MIT，声明见 [NOTICE](https://github.com/xcc3641/even_edge/blob/main/NOTICE)。

[demo]: https://xcc3641.github.io/even_edge/
