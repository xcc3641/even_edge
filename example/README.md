# even_edge example

A web page with plain `Text` and `EvenEdgeText` side by side. Drag the edge of a column, or move the sliders.

```sh
flutter run -d chrome
```

The Cases tab shows every kind of text this was tried on: speech, names, numbers, emoji, web addresses, other scripts, large text, and text written as you watch.

The Story tab puts everything on one page: words you can tap, highlighted words, a large first letter, speech in italics and ruled lines.

A view can be linked to: `?page=story&width=343&size=18&font=sans&level=natural`, or `?page=cases&group=Hard`. `?page=bench` times the layout and prints the result.

The passages were written for this example. The fonts are PT Serif and Varela Round (SIL OFL) and Roboto (Apache 2.0); their licenses are in `fonts/`.
