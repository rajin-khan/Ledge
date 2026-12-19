#!/bin/zsh
set -euo pipefail
cd "${0:A:h}/.."
mkdir -p .build
xcrun clang -std=c11 -Wall -Wextra -Werror -ISources/Platform Tests/ContactFilterTests.c -o .build/filter-tests
.build/filter-tests
xcrun swiftc -module-cache-path "${CLANG_MODULE_CACHE_PATH:-$PWD/.build/modules}" -swift-version 5 Sources/Core/*.swift Tests/Tests.swift -o .build/gesture-tests
.build/gesture-tests
