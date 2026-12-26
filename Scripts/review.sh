#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
slug="${1:?Specify a family slug}"
[[ "$slug" =~ ^[a-z][a-z0-9]*$ ]] || exit 2
out="$PWD/.build/reviews/$slug"
mkdir -p "$out"
files=("Characters/$slug.swift")
for rig in Sources/*Rig.swift; do
    [[ "$rig" == Sources/SoftRig.swift ]] || files+=("$rig")
done
cat > "$out/main.swift" <<SWIFT
import AppKit
let catalog = family_$slug
sheet(catalog,catalog[0].actions,"actions.png",columns:8,scale:160)
writePNG(bitmap(8*120, catalog.count*240) { p in
    for (i,pal) in catalog.enumerated() {
        for j in 0..<16 {
            let x = (j%8)*120, y = (i*2+j/8)*120
            p.c.setFillColor(p.color(j<8 ? "E8EDF9":"333044"))
            p.c.fill(CGRect(x:x,y:y,width:120,height:120))
            let pose = Pose.sample(j<8 ? .run : pal.pokemon ? .idle:.special,Double(j%8)/8,angle:Double(j%8)*Double.pi/4)
            let k = j<8 ? 0.7 : 0.49
            p.group(Double(x+60),Double(y+60),0,k,k) { pal.draw(p,pose) }
        }
    }
},"motion.png")
validate(catalog,samples:32)
SWIFT
swiftc Sources/{Kit,Gait,CircleLove,Motion,PointerAnchor,Renderer,Checks,Typing,SoftRig}.swift "${files[@]}" "$out/main.swift" -o "$out/check"
if [[ "$slug" == softpocketpets ]]; then mkdir -p "$out/Resources"; cp Resources/Pocket.{js,metal} "$out/Resources/"; fi
(cd "$out" && ./check)
echo "$out/actions.png"
echo "$out/motion.png"
