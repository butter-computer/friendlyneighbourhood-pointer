#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/showcase Docs/Media
swiftc -O -whole-module-optimization Sources/{Kit,Gait,Motion,PointerAnchor,CircleLove,SoftRig,KittenRig,PocketRig,Renderer}.swift Characters/{Collection,softpokepika,softpokeevee,softpokeghost,softbunny,softcats,softsnow,softdog,softfox,softotter,softplush,softpocketpets}.swift Scripts/Movement/main.swift -o .build/showcase/movement
.build/showcase/movement | ffmpeg -v error -y -f rawvideo -s 1792x600 -pix_fmt rgba -r 60 -i - -c:v libx264 -threads 5 -crf 16 -preset veryfast -pix_fmt yuv420p -movflags faststart Docs/Media/movement.mp4
