#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build
dest=".build/Pointer Pals.app"
tmp=$(mktemp -d .build/compile.XXXXXX)
trap 'rm -rf "$tmp"' EXIT
contents="$tmp/Pointer Pals.app/Contents"
mkdir -p "$contents/MacOS" "$contents/Resources"

cp Info.plist "$contents/"
cp Resources/{Pocket.js,Pocket.metal,Three-LICENSE.txt} "$contents/Resources/"

exe="$contents/MacOS/PointerPals"
swiftc -swift-version 5 -O -whole-module-optimization -target "$(uname -m)-apple-macosx14.0" Sources/*.swift Characters/{Collection,softpokepika,softpokeevee,softpokeghost,softbunny,softcats,softsnow,softdog,softfox,softotter,softplush,softpocketpets}.swift -o "$exe"
"$exe" --icon "$tmp/icon.png"
mkdir "$tmp/Pal.iconset"
for i in 16 32 128 256 512; do
    sips -z "$i" "$i" "$tmp/icon.png" --out "$tmp/Pal.iconset/icon_${i}x${i}.png" >/dev/null
    sips -z "$((i*2))" "$((i*2))" "$tmp/icon.png" --out "$tmp/Pal.iconset/icon_${i}x${i}@2x.png" >/dev/null
done
iconutil -c icns "$tmp/Pal.iconset" -o "$contents/Resources/Pal.icns"
codesign --force --sign - "$tmp/Pointer Pals.app"
codesign --verify --strict "$tmp/Pointer Pals.app"
if [ -d "$dest" ]; then mv "$dest" "$tmp/previous.app"; fi
mv "$tmp/Pointer Pals.app" "$dest"
echo "Built $dest"
