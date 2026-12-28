## 0.2.1

* With `ragDepth`, lines fill the width first. A line used to be drawn in to
  match a short one before it, and gave up a word for any break that read a
  little better. Now each em short of the edge costs the same wherever it
  falls, so a word moves down only where the break is worth the room. In a
  column of 35 characters more lines reach the edge and fewer fall well short
  of it, for a few more small words left at a line's end.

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
