#!/bin/sh
set -eu
mkdir -p .build/KeyFloat.iconset
swift -module-cache-path .build/modules Packaging/Art.swift
iconutil -c icns .build/KeyFloat.iconset -o Assets/KeyFloat.icns
tiffutil -cathidpicheck Assets/Install.png Assets/Install@2x.png -out .build/Install.tiff
