#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build Site/assets/pals
work=$(mktemp -d .build/site.XXXXXXXX)
trap 'rm -rf "$work"' EXIT
command -v cwebp >/dev/null || { echo 'Install WebP with brew install webp'; exit 1; }
swiftc -O -whole-module-optimization Sources/{Kit,Gait,Motion,PointerAnchor,CircleLove,SoftRig,KittenRig,PocketRig,Renderer}.swift Characters/{Collection,softpokepika,softpokeevee,softpokeghost,softbunny,softcats,softsnow,softdog,softfox,softotter,softplush,softpocketpets}.swift Scripts/WebPals/main.swift -o "$work/export"
"$work/export" "$work"
for file in "$work"/*.png; do
    cwebp -quiet -lossless -m 3 "$file" -o "Site/assets/pals/$(basename "$file" .png).webp"
done
cp "$work/pals.json" Site/assets/pals/
