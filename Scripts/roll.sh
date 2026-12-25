#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build Previews
swiftc Sources/{Kit,Gait,CircleLove,SoftRig,KittenRig,PocketRig,Renderer}.swift Characters/{Collection,softpokepika,softpokeevee,softpokeghost,softbunny,softcats,softsnow,softdog,softfox,softotter,softplush,softpocketpets}.swift Scripts/RollPreview/main.swift -o .build/roll
.build/roll --video | ffmpeg -loglevel error -y -f rawvideo -pix_fmt rgba -s 1200x560 -r 60 -i - -c:v libx264 -crf 15 -preset veryfast -pix_fmt yuv420p -movflags faststart Previews/Rolls.mp4
