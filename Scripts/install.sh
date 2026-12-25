#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
src=".build/Pointer Pals.app"
target="$HOME/Applications/Pointer Pals.app"
bin="Contents/MacOS/PointerPals"
bundle="local.nihal.pointerpals"

if (( $# > 1 )) || [[ $# == 1 && "$1" != --test ]]; then
    echo "Usage: Scripts/install.sh [--test]" >&2
    exit 2
fi
codesign --verify --strict "$src"
"$src/$bin" --test
if [[ ${1:-} == --test ]]; then exit 0; fi

mkdir -p "$HOME/Applications"
if [[ -L "$target" || ( -e "$target" && "$(plutil -extract CFBundleIdentifier raw "$target/Contents/Info.plist")" != "$bundle" ) ]]; then
    echo "Another app or link already uses $target. No changes made." >&2
    exit 1
fi

# Prepare the replacement on the destination volume before quitting the old app.
stage=$(mktemp -d "$HOME/Applications/.pointer-pals.XXXXXXXX")
new="$stage/Pointer Pals.app"
backup="$stage/previous"
ditto "$src" "$new"
codesign --verify --strict "$new"

stop_app() {
    swift -e 'import AppKit
    let url = URL(fileURLWithPath: CommandLine.arguments[1]).resolvingSymlinksInPath()
    for app in NSRunningApplication.runningApplications(withBundleIdentifier:CommandLine.arguments[2])
        where app.bundleURL?.resolvingSymlinksInPath().path == url.path {
        app.terminate()
        for _ in 0..<50 where !app.isTerminated { RunLoop.current.run(until:Date().addingTimeInterval(0.05)) }
        if !app.isTerminated { exit(1) }
    }' "$target" "$bundle"
}

rollback() {
    echo "Installation failed. Staging folder: $stage" >&2
    if [[ ! -e "$new" && -d "$target" ]]; then
        stop_app
        mv "$target" "$new"
    fi
    if [[ -d "$backup" && ! -e "$target" ]]; then
        mv "$backup" "$target"
        open "$target"
    fi
}
trap rollback EXIT
if [[ -d "$target" ]]; then
    stop_app
    mv "$target" "$backup"
fi
mv "$new" "$target"
codesign --verify --strict "$target"
open "$target"
sleep 1
for i in {1..40}; do
    if ps -ax -o comm= | grep -Fx "$target/$bin" >/dev/null; then
        trap - EXIT
        if [[ -d "$backup" ]]; then
            archive=$(mktemp -d .build/backup.XXXXXXXX)
            mv "$backup" "$archive/Pointer Pals.backup"
            echo "Previous app saved in $archive"
        fi
        rmdir "$stage"
        echo "Installed and running: $target"
        exit 0
    fi
    sleep 0.25
done
echo "Could not verify the running app at $target." >&2
exit 1
