#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build
frames=$(mktemp -d .build/loop.XXXXXXXX)
trap 'rm -rf "$frames"' EXIT
for name in black-cat gastly puddle; do
    src="Docs/Media/$name"
    mkdir "$frames/$name"
    ffmpeg -v error -i "$src.mp4" -vf 'fps=25,scale=864:540:flags=lanczos' -compression_level 1 "$frames/$name/%04d.png"
    img2webp -loop 0 -kmin 0 -lossy -m 3 -q 87 -d 40 "$frames/$name/"*.png -o "$src.webp"
done
