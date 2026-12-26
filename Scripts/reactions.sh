#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/reactions Previews
swiftc -O -whole-module-optimization Sources/{Kit,Gait,Motion,PointerAnchor,CircleLove,SoftRig,KittenRig,PocketRig,Renderer}.swift Characters/{Collection,softpokepika,softpokeevee,softpokeghost,softbunny,softcats,softsnow,softdog,softfox,softotter,softplush,softpocketpets}.swift Scripts/Reactions/main.swift -o .build/reactions/render
.build/reactions/render
for scene in Reactions AllPals; do
    options=()
    size=1440x1020
    if [[ "$scene" == AllPals ]]; then options=(--all); size=1792x664; fi
    .build/reactions/render --movie ${options[@]+"${options[@]}"} | ffmpeg -v error -y -f rawvideo -s "$size" -pix_fmt rgba -r 60 -i - -c:v libx264 -threads 5 -crf 16 -preset veryfast -pix_fmt yuv420p -movflags faststart "Previews/$scene.mp4"
done
