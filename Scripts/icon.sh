#!/bin/zsh
set -euo pipefail
cd "${0:A:h}/.."
mkdir -p .build Docs/Images
xcrun swiftc -O -module-cache-path "${CLANG_MODULE_CACHE_PATH:-$PWD/.build/modules}" Tools/Icon.swift -o .build/draw-icon
.build/draw-icon
