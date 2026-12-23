#!/bin/sh
set -eu
cd "$(dirname "$0")"
identity=-
case "${1:-}" in
    --development)
        ids=$(security find-identity -v -p codesigning | awk '/"Apple Development:/ {print $2}')
        if [ "$(printf '%s\n' "$ids" | grep -c '^[[:xdigit:]]\{40\}$')" != 1 ]; then
            echo "Expected one valid Apple Development identity. Previous build preserved." >&2
            exit 1
        fi
        identity=$ids ;;
    "")
        if [ -d dist/KeyFloat.app ] && codesign -dr - dist/KeyFloat.app 2>&1 | grep -q 'anchor apple'; then
            echo "Use sh build.sh --development to keep the existing signing identity." >&2
            exit 1
        fi ;;
    *) echo 'sh build.sh [--development]' >&2; exit 2 ;;
esac
mkdir -p .build
stage=$(mktemp -d .build/stage.XXXXXXXX)
app="$stage/KeyFloat.app"
mkdir -p "$app/Contents/MacOS" .build/modules dist
swiftc -swift-version 5 -O -module-cache-path .build/modules -target "$(uname -m)-apple-macosx14.0" Sources/*.swift -o "$app/Contents/MacOS/KeyFloat"
cp Info.plist "$app/Contents/"
mkdir -p "$app/Contents/Resources"
cp Assets/KeyFloat.icns "$app/Contents/Resources/"
codesign --force --sign "$identity" "$app"
codesign --verify --strict "$app"
if [ -e dist/KeyFloat.app ]; then mv dist/KeyFloat.app "$stage/previous.app"; fi
if ! mv "$app" dist/; then
    if [ -e "$stage/previous.app" ]; then mv "$stage/previous.app" dist/KeyFloat.app; fi
    exit 1
fi
if [ -e "$stage/previous.app" ]; then mv "$stage/previous.app" ".build/previous-${stage##*.}.backup"; fi
rmdir "$stage"
