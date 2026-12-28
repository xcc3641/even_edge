## 0.2.0

* `EvenEdgeOptions.ragDepth`: with `calm`, the lines keep to the full width and
  end within this share of it, instead of settling on a narrower width of
  their own. For narrow columns, where that could leave the right side bare.
* `EvenEdgeOptions.maxWordSpacing` and `maxTracking` now work with `calm`
  too: a line may draw its word spaces and its letters in by up to that much
  to take one more word. Nothing is ever let out, the spaces stop giving at a
  fifth of an em, and both stay off unless set.
* A text with inline widgets is no longer laid out twice when a widget's size
  comes back a hair off the size it was given.
* `calm` avoids beginning or ending two lines running with the same word.
* Fixed: `calm` planned a break after a dash that an opening quotation mark
  follows ("them—“I"). Flutter never breaks there, so such a paragraph was set
  again with less room.

## 0.1.0

* First version: `EvenEdgeText`, `EvenEdgeLayout` and `EvenEdgeWidgetSpan`.
* `EvenEdgeLevel.calm`, the default, works with line breaks alone.
* `EvenEdgeLevel.natural` and `meticulous` are a Flutter port of the English,
  left-aligned part of Good Rag.
