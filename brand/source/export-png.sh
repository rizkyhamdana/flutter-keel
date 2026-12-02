#!/usr/bin/env bash
# Renders the PNG exports from the SVGs with headless Chrome.
# Usage: brand/source/export-png.sh   (from the repo root, macOS or Linux with Chrome)
set -eu
cd "$(dirname "$0")/.."
chrome=${CHROME:-"/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"}
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
render() { # render SVG OUT WIDTH HEIGHT
  printf '<html><body style="margin:0;background:transparent"><img src="%s" width="%s" height="%s"></body></html>' \
    "file://$PWD/$1" "$3" "$4" > "$tmp/page.html"
  "$chrome" --headless=new --disable-gpu --hide-scrollbars --default-background-color=00000000 \
    --screenshot="$PWD/$2" --window-size="$3,$4" "file://$tmp/page.html" >/dev/null 2>&1
  echo "wrote brand/$2"
}
mkdir -p png
render logo/mark-flat.svg png/favicon-32.png 32 32
render logo/mark.svg png/apple-touch-icon.png 180 180
render logo/mark.svg png/mark-512.png 512 512
render social-preview.svg png/social-preview.png 1280 640
