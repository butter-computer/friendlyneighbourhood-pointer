#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build/icons Previews
swiftc Sources/{Kit,Gait,CircleLove,SoftRig,KittenRig,Renderer,AppIcon}.swift Characters/softcats.swift Scripts/IconPreview/main.swift -o .build/icons/compare
.build/icons/compare
