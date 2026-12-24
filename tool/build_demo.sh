#!/bin/sh
# Builds the demo into example/build/web, for the address in pubspec.yaml or
# for the one given:
#
#   tool/build_demo.sh
#   tool/build_demo.sh http://localhost:8000/
#
# FLUTTER says which Flutter to build with.
set -eu
cd "$(dirname "$0")/.."

url=${1:-$(sed -n 's/^homepage: //p' pubspec.yaml)}
path=/${url#*://*/}

cd example
${FLUTTER:-flutter} build web --release --wasm --no-web-resources-cdn --base-href "$path"
url=$url perl -pi -e 's/DEMO_URL/$ENV{url}/g' build/web/index.html
# Only for debugging the engine, and larger than all the rest.
find build/web/canvaskit -name '*.symbols' -delete
echo "Built for $url"
