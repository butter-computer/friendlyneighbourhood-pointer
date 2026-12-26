#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p Docs/Media .build/showcase
swiftc -O -whole-module-optimization $(find Sources -name '*.swift' ! -name main.swift) Characters/{Collection,softpokepika,softpokeevee,softpokeghost,softbunny,softcats,softsnow,softdog,softfox,softotter,softplush,softpocketpets}.swift Scripts/Showcase/*.swift -o .build/showcase/render
names=(black-cat gastly puddle eevee)
for i in 0 1 2 3; do
    if [[ "${1:-}" == --stills ]]; then
        .build/showcase/render "$i"
        continue
    fi
    out="Docs/Media/${names[i]}"
    .build/showcase/render "$i" --movie | ffmpeg -v error -y -f rawvideo -pix_fmt rgba -s 1440x900 -r 60 -i - -c:v libx264 -threads 6 -crf 15 -preset veryfast -pix_fmt yuv420p -movflags faststart "$out.mp4"
done
if [[ "${1:-}" != --stills ]]; then
    printf "file '../../Docs/Media/%s.mp4'\n" "${names[@]}" > .build/showcase/clips.txt
    ffmpeg -v error -y -f concat -safe 0 -i .build/showcase/clips.txt -c copy -movflags faststart Docs/Media/friendlyneighbourhood-pointer.mp4
fi
