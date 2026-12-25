#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
exe="${1:-.build/Pointer Pals.app/Contents/MacOS/PointerPals}"
mkdir -p Previews
work=$(mktemp -d .build/picker.XXXXXX)
trap 'rm -rf "$work"' EXIT
# The system compositor draws the glass. Capture only our popover by its window ID.
POINTER_PALS_TEST_WINDOW="$work/id" "$exe" --check-app &
pid=$!
for i in {1..80}; do
    if [[ -s "$work/id" ]]; then break; fi
    sleep 0.04
done
if [[ -s "$work/id" ]]; then
    sleep 0.45
    /usr/sbin/screencapture -x -o -l "$(cat "$work/id")" "$work/Picker.png" && mv "$work/Picker.png" Previews/MenuBar.png
fi
wait "$pid"
