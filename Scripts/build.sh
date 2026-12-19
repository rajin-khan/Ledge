#!/bin/zsh
# Build into a temporary directory first. Only replace our own verified output.
set -euo pipefail
cd "${0:A:h}/.."
mkdir -p .build
build=$(mktemp -d "$PWD/.build/stage.XXXXXXXX")
trap 'rm -rf "$build"' EXIT
export CLANG_MODULE_CACHE_PATH="${CLANG_MODULE_CACHE_PATH:-$PWD/.build/modules}"
plist=Resources/Info.plist
identifier=$(plutil -extract CFBundleIdentifier raw "$plist")
app="$build/Ledge.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$plist" "$app/Contents/"
cp Resources/{Ledge.icns,Trackpad.svg,LeckerliOne-Regular.ttf,OFL.txt} "$app/Contents/Resources/"
cp LICENSE "$app/Contents/Resources/"
case "${1:-native}" in
    native) archs=($(uname -m)); output=native ;;
    universal) archs=(arm64 x86_64); output=universal ;;
    screenshots) archs=($(uname -m)); output=screenshots ;;
    *) echo "Usage: $0 [native|universal|screenshots]" >&2; exit 2 ;;
esac
sparkle=$(Scripts/sparkle.sh)
flags=(-F "$sparkle" -framework Sparkle -Xlinker -rpath -Xlinker @executable_path/../Frameworks
       -swift-version 5 -Osize -whole-module-optimization -module-name Ledge -Xlinker -dead_strip)
if [[ "$output" = screenshots ]]; then flags+=(-D SCREENSHOTS); fi
slices=()
for cpu in "${archs[@]}"; do
    minimum=$(plutil -extract "LSMinimumSystemVersionByArchitecture.$cpu" raw "$plist")
    target="$cpu-apple-macos$minimum"
    xcrun clang -target "$target" -Os -Wall -Wextra -Wno-unused-parameter -Werror -c Sources/Platform/Touch.c -o "$build/$cpu.o"
    xcrun swiftc -module-cache-path "$CLANG_MODULE_CACHE_PATH" -target "$target" "${flags[@]}" \
        -import-objc-header Sources/Platform/Touch.h Sources/{App,Core,Platform}/*.swift "$build/$cpu.o" -o "$build/$cpu"
    xcrun strip -x "$build/$cpu"
    slices+=("$build/$cpu")
done
binary="$app/Contents/MacOS/Ledge"
xcrun lipo -create "${slices[@]}" -output "$binary"
framework="$app/Contents/Frameworks/Sparkle.framework"
mkdir -p "$app/Contents/Frameworks"
ditto --norsrc --noextattr "$sparkle/Sparkle.framework" "$framework"
cp "$sparkle/LICENSE" "$app/Contents/Resources/Sparkle-LICENSE"
# This app is unsandboxed. Omit sandbox-only helpers and development files.
for part in XPCServices Headers PrivateHeaders Modules; do
    rm -rf "$framework/$part" "$framework/Versions/B/$part"
done
sign=(--force --sign "${SIGN_IDENTITY:--}")
# Ad hoc signatures lack a Team ID for hardened runtime library validation.
if [[ "${SIGN_IDENTITY:--}" != "-" ]]; then sign+=(--options runtime); fi
if [[ "${SIGN_IDENTITY:--}" = 'Developer ID Application:'* ]]; then sign+=(--timestamp); else sign+=(--timestamp=none); fi
for part in Autoupdate Updater.app; do
    codesign "${sign[@]}" "$framework/Versions/B/$part"
done
codesign "${sign[@]}" "$framework"
codesign "${sign[@]}" --identifier "$identifier" "$app"
codesign --verify --strict --all-architectures "$app"
xcrun lipo -archs "$binary"
dest="$PWD/.build/$output"
mkdir -p "$dest"
if [[ -e "$dest/Ledge.app" ]]; then
    [[ "$(plutil -extract CFBundleIdentifier raw "$dest/Ledge.app/Contents/Info.plist")" = "$identifier" ]] || exit 1
    mv "$dest/Ledge.app" "$build/previous.app"
fi
mv "$app" "$dest/Ledge.app"
echo "$dest/Ledge.app"
