#!/bin/zsh
set -euo pipefail

cd "${0:A:h}/.."
build_dir=/private/tmp/appleheic2exr-regression-build
mkdir -p "$build_dir"

xcrun clang++ -std=c++20 -mmacosx-version-min=15.0 \
  -I Vendor/UltraHDR \
  -I HDRHeicConverter/Core/Bridge \
  -c HDRHeicConverter/Core/Bridge/UltraHDRBridge.mm \
  -o "$build_dir/UltraHDRBridge.o"

xcrun swiftc -target arm64-apple-macos15.0 \
  -module-cache-path "$build_dir/ModuleCache" \
  -import-objc-header HDRHeicConverter/HDRHeicConverter-Bridging-Header.h \
  -Xcc -IVendor/UltraHDR \
  -Xcc -IHDRHeicConverter/Core/Bridge \
  HDRHeicConverter/Core/Services/JpegGainMapWriter.swift \
  Tests/UltraHDRWriterRegression.swift \
  "$build_dir/UltraHDRBridge.o" \
  -L Vendor/UltraHDR -lUltraHDR -lc++ \
  -framework CoreImage -framework ImageIO -framework CoreGraphics \
  -o "$build_dir/UltraHDRWriterRegression"

"$build_dir/UltraHDRWriterRegression"
