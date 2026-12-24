#!/bin/sh
# Draws the pictures in doc/, the share picture and the icons. Needs ffmpeg and
# rsvg-convert.
set -eu
cd "$(dirname "$0")/.."

frames=$(mktemp -d)
(cd example && flutter test --dart-define=frames="$frames" tool/pictures_test.dart)
for name in light-wide light-narrow dark-wide dark-narrow; do
  ffmpeg -v error -y -f concat -safe 0 -i "$frames/$name.txt" -filter_complex \
    '[0]split[a][b];[a]palettegen=max_colors=48[p];[b][p]paletteuse=dither=none' \
    -fps_mode vfr "doc/compare-$name.gif" &
done
wait

for size in 192 512; do
  rsvg-convert -w $size tool/icon.svg -o example/web/icons/Icon-$size.png
done
rsvg-convert -w 64 tool/icon.svg -o example/web/favicon.png
