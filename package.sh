#!/bin/sh
set -eu
cd "$(dirname "$0")"
app=dist/KeyFloat.app
codesign --verify --strict "$app"
version=$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")
image="dist/KeyFloat-$version-$(uname -m)-guided.dmg"
mkdir -p .build
tiffutil -cathidpicheck Assets/Install.png Assets/Install@2x.png -out .build/Install.tiff
uv run --project Packaging --locked dmgbuild -s Packaging/settings.py "KeyFloat" "$image"
hdiutil verify "$image"
shasum -a 256 "$image" > "$image.sha256"
