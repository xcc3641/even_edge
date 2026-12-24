#!/bin/sh
# The address of the demo is the homepage in pubspec.yaml. Everything else
# follows it: the build, the workflow and the link in each README.
#
#   tool/demo_url.sh                         prints it, and fails if a README differs
#   tool/demo_url.sh https://example.com/    changes it everywhere
set -eu
cd "$(dirname "$0")/.."

if [ $# -gt 0 ]; then
  case $1 in
    https://*/) ;;
    *) echo "Give an https address that ends in a slash." >&2; exit 2 ;;
  esac
  url=$1 perl -pi -e 's{^homepage: .*}{homepage: $ENV{url}}' pubspec.yaml
  url=$1 perl -pi -e 's{^\[demo\]: .*}{[demo]: $ENV{url}}' README.md README.zh-CN.md
fi

url=$(sed -n 's/^homepage: //p' pubspec.yaml)
for readme in README.md README.zh-CN.md; do
  if ! grep -qxF "[demo]: $url" "$readme"; then
    echo "$readme links to another demo than pubspec.yaml: $url" >&2
    exit 1
  fi
done
echo "$url"
