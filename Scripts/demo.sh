#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
exe=".build/Pointer Pals.app/Contents/MacOS/PointerPals"
mkdir -p Previews
"$exe" --sheets Previews
frames=$(mktemp -d .build/frames.XXXXXX)
trap 'rm -rf "$frames"' EXIT
"$exe" --movie "$frames"
ffmpeg -hide_banner -loglevel error -y -framerate 30 -i "$frames/%04d.png" -c:v libx264 -crf 16 -pix_fmt yuv420p -movflags faststart Previews/PointerPals.mp4
