#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build Site/assets/pals
work=$(mktemp -d .build/site.XXXXXXXX)
trap 'rm -rf "$work"' EXIT
command -v cwebp >/dev/null || { echo 'Install WebP with brew install webp'; exit 1; }
swiftc -O -whole-module-optimization Sources/{Kit,Gait,Motion,Typing,PointerAnchor,CircleLove,SoftRig,KittenRig,PocketRig,Renderer}.swift Characters/{Collection,softpokeevee,softbunny,softcats,softsnow,softdog,softpokeghost,softplush,softpocketpets}.swift Scripts/WebPals/main.swift -o "$work/export"
if [[ ${1:-} == --proof ]]; then
    mkdir -p Previews
    "$work/export" Previews --proof
    exit 0
fi
"$work/export" "$work" "${1:-}"
mkdir "$work/out"
find "$work" -name '*.png' -print0 | xargs -0 -P 4 -n 1 bash -c '
    cwebp -quiet -lossless -m 2 "$0" -o "$(dirname "$0")/out/$(basename "$0" .png).webp"
'
cp "$work/out"/*.webp Site/assets/pals/
if [[ -f "$work/pals.json" ]]; then cp "$work/pals.json" Site/assets/pals/; fi
