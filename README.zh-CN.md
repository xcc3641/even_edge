<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/xcc3641/even_edge/main/doc/compare-dark.gif">
    <img src="https://raw.githubusercontent.com/xcc3641/even_edge/main/doc/compare-light.gif" width="800" alt="同一段英文，栏宽来回变化。用 Text 总有词掉队，用 EvenEdgeText 没有。">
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

`Text` 只管把一行填满再换行：句子的最后一个词掉到下一行，“Mr.” 和名字分了家，段落末行只剩一个词。`EvenEdgeText` 看完整段再决定在哪里换行。它不改字、不加字，也不加连字符。

> 只处理英文等拉丁字母文字。中文段落会按普通 `Text` 排。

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
    <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/xcc3641/even_edge/main/doc/levels-dark.png">
    <img src="https://raw.githubusercontent.com/xcc3641/even_edge/main/doc/levels-light.png" width="860" alt="同一段文字的三档效果。从 calm 到 meticulous，右边缘越来越齐，间距也改得越来越多。">
  </picture>
</p>

| 档位 | 改什么 | 适合 |
| --- | --- | --- |
| `calm`（默认） | 只改换行 | 手机、窄栏、大多数文字 |
| `natural` | 也微调间距 | 栏宽一些，想要右边更齐 |
| `meticulous` | 间距调整再大一倍 | 右边最齐，能接受间距看得出来 |

```dart
EvenEdgeText(
  text,
  options: EvenEdgeOptions(level: EvenEdgeLevel.natural),
)
```

## 什么时候退回普通排版

遇到这些情况，换行和 `Text` 一样：

- 居中、两端对齐、右对齐，或从右往左的文字
- `maxLines` 放不下，或宽度没有限制
- 读者在系统里设置了自己的字距或词距
- `options` 设为 `EvenEdgeOptions.off`

某一段里有非拉丁文字，或有比栏还宽的词，就只有这一段退回。

## 限制

- 规则为英文写。其他拉丁字母语言能用，但没有专门的规则。
- 大多数宽度会变好，不是每个宽度都行，有时仍会有词掉队。
- 不支持连字符断词。
- 把栏拖宽时，偶尔有词会退回下一行，普通 `Text` 不会这样。

## 速度

200 个词换一个宽度重排，约 1 毫秒（Chrome，Apple 芯片的 Mac）。宽度没变时重建不用重算。

## 更多

[详细指南（英文）](https://github.com/xcc3641/even_edge/blob/main/doc/guide.md)：逐字出现的文字、把词换成组件、在自己的 painter 里用、测试

## 致谢

`natural` 和 `meticulous` 移植自 Jean Chen 的 [Good Rag](https://github.com/jeanxcrj/good-rag)（[goodrag.design](https://goodrag.design/)）中英文左对齐的部分，按 MIT 许可使用。方法是 Jean Chen 的，默认档也由此发展而来。本包与 Good Rag 没有隶属关系。

## 许可证

MIT。Good Rag © 2026 Jean Chen，MIT，声明见 [NOTICE](https://github.com/xcc3641/even_edge/blob/main/NOTICE)。

[demo]: https://xcc3641.github.io/even_edge/
