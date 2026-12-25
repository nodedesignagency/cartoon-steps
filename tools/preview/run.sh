#!/usr/bin/env bash
# Checks the engine and draws the demo from it, without Xcode.
#
#   tools/preview/run.sh              # previews/demo.mp4 with its sound, in about two minutes
#   tools/preview/run.sh 4.2 9.5      # those moments, side by side, as build/look.png. BIG=1 for up to three, bigger
#   CALM=1 tools/preview/run.sh ...   # with Reduce Motion
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p build previews
"${SWIFTC:-swiftc}" -O -swift-version 5 CoughUp/Engine/*.swift tools/preview/main.swift -o build/preview
if [[ $# -gt 0 ]]; then ./build/preview at "$@"; node tools/preview/render.js look ${BIG:+big}; else ./build/preview 60; node tools/preview/render.js; python3 tools/sound/track.py; fi
