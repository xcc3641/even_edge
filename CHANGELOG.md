## 0.2.3

* With `ragDepth`, the line that opens an indented paragraph is no longer the
  one chosen to stop early. Half its indent counts as room left on the right,
  so where a line has to end short it is one further down, not the first,
  which is already short on the left.

## 0.2.2

* With `ragDepth`, no line is emptied to fill the others. How short a line
  fell stopped counting past a point, so a paragraph could leave two words on
  its first line and fill the rest. Now the further in a line ends the more it
  costs, without end, and room that has to be left is shared out over the
  lines.
* `calm` holds a name together more: a break between two capitalised words in
  mid-sentence, as in “Four Socks | Campground”, costs as much as one after
  “the”.
* `calm` keeps the same word from opening two lines running, or closing them,
  where it used to let that pass for little.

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
