#!/bin/bash
set -eu
cd "$(dirname "$0")/../.."
deps="${TAGALONG:-../Tagalong}/node_modules"
NODE_PATH="$(cd "$deps" && pwd)" "$deps/.bin/esbuild" Scripts/Pocket/bridge.js --bundle --platform=neutral --format=iife --main-fields=module,main --target=es2021 --minify --global-name=Pocket --outfile=Resources/Pocket.js
cp "$deps/three/LICENSE" Resources/Three-LICENSE.txt
