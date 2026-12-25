#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

if (( $# > 1 )) || [[ $# == 1 && "$1" != --test ]]; then
    echo "Usage: ./install.sh [--test]" >&2
    exit 2
fi
[[ "$(uname -s)" == Darwin && $EUID != 0 ]] || { echo "Run as the signed-in Mac user, without sudo." >&2; exit 1; }
os=$(sw_vers -productVersion)
(( ${os%%.*} >= 14 )) || { echo "Pointer Pals needs macOS 14 or newer." >&2; exit 1; }
sdk=$(xcrun --sdk macosx --show-sdk-version)
(( ${sdk%%.*} >= 26 )) || { echo "Update Apple Command Line Tools or Xcode for the macOS 26 SDK." >&2; exit 1; }

./Scripts/build.sh
exec ./Scripts/install.sh "$@"
