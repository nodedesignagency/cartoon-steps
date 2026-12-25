#!/usr/bin/env bash
# Checks what it can without Xcode: the views against stand-ins for Apple's frameworks, and the shader as C++.
# It finds typing mistakes and wrong names. It isn't Apple's SDK, so only a build in Xcode proves the app.
set -euo pipefail
cd "$(dirname "$0")/../.."
SWIFTC="${SWIFTC:-swiftc}"; B=build/check; mkdir -p "$B/src"
"$SWIFTC" -swift-version 5 -emit-module -module-name SwiftUI -parse-as-library tools/check/SwiftUI.swift -o "$B/SwiftUI.swiftmodule"
for module in UIKit CoreText Accessibility ImageIO MetalKit; do
  echo '@_exported import SwiftUI' > "$B/$module.swift"
  "$SWIFTC" -swift-version 5 -emit-module -module-name $module -parse-as-library -I "$B" "$B/$module.swift" -o "$B/$module.swiftmodule"
done
# Selectors are Objective-C's, which isn't here.
sed '/^#Preview/,$d' CoughUp/Views/RootView.swift > "$B/src/RootView.swift"
sed 's/#selector(tick)/Selector("tick")/; s/@objc private func/private func/' CoughUp/Views/Show.swift > "$B/src/Show.swift"
"$SWIFTC" -swift-version 5 -typecheck -parse-as-library -I "$B" $(find CoughUp -name '*.swift' ! -name RootView.swift ! -name Show.swift) "$B/src/RootView.swift" "$B/src/Show.swift"
echo "views ok (against stand-ins, not Apple's)"

# Metal's swizzles and attributes, as C++ can read them.
sed -E 's/\[\[[^]]*(\([0-9]+\))?\]\]//g; s/\.(xy|zw|yx)\b/.\1()/g; s/#include <metal_stdlib>/#include "metal_stdlib"/' CoughUp/Views/Art.metal > "$B/art.h"
grep -oE 'from: Vec\([^)]*\), to: Vec\([^)]*\)' CoughUp/Engine/Bones.swift | grep -oE -- '-?[0-9]+\.[0-9]+' | paste - - - - | awk '{l=sqrt(($3-$1)^2+($4-$2)^2); print $1, $2, 0, 1, $1, $2, ($3-$1)/l, ($4-$2)/l}' > "$B/bones.txt"
"${CXX:-$(dirname "$SWIFTC")/clang++}" -std=c++17 -Wall -Wno-unused-parameter -I tools/check -I "$B" tools/check/shader.cpp -o "$B/shader" && "$B/shader" CoughUp/Resources/josh.net "$B/bones.txt"
