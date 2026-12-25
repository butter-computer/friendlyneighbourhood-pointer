#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build "${1:-Previews/Audit}"
swiftc -O -whole-module-optimization Sources/{Kit,Gait,CircleLove,Motion,SoftRig,KittenRig,PointerAnchor,PocketRig,Renderer}.swift Characters/{Collection,softpokepika,softpokeevee,softpokeghost,softbunny,softcats,softsnow,softdog,softfox,softotter,softplush,softpocketpets}.swift Scripts/RangePreview/main.swift -o .build/range
.build/range --movie | ffmpeg -loglevel error -y -f rawvideo -pix_fmt rgba -s 1792x512 -r 60 -i - -c:v libx264 -crf 15 -preset veryfast -pix_fmt yuv420p -movflags faststart "${1:-Previews/Audit}/Dragging.mp4"
.build/range "${1:-Previews/Audit}" --check | tee "${1:-Previews/Audit}/range.txt"
