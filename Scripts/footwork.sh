#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/footwork/preview Previews
swiftc -O -whole-module-optimization $(find Sources -name '*.swift' ! -name main.swift) Characters/{Collection,softpokepika,softpokeevee,softpokeghost,softbunny,softcats,softsnow,softdog,softfox,softotter,softplush,softpocketpets}.swift Scripts/Footwork/main.swift -o .build/footwork/preview/show
.build/footwork/preview/show | ffmpeg -v error -y -f rawvideo -pix_fmt rgba -s 1792x654 -r 60 -i - -c:v libx264 -threads 5 -crf 16 -preset veryfast -pix_fmt yuv420p -movflags faststart Previews/Footwork.mp4
