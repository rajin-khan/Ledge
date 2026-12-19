#!/bin/zsh
set -euo pipefail
cd "${0:A:h}/.."
version=$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)
folder="$PWD/dist/Ledge-$version"
app="$folder/Ledge.app"
dmg="$folder/Ledge-$version-universal.dmg"
mkdir -p .build
tmp=$(mktemp -d "$PWD/.build/verify.XXXXXXXX")
mount="$tmp/volume"
cleanup() {
    if [[ -d "$mount" ]]; then
        hdiutil detach "$mount" -quiet || { echo "Could not eject $mount" >&2; return 1; }
    fi
    rm -rf "$tmp"
}
trap cleanup EXIT
check_bundle() {
    local bundle="$1"
    codesign --verify --deep --all-architectures --strict --verbose "$bundle"
    plutil -lint "$bundle/Contents/Info.plist"
    [[ "$(plutil -extract CFBundleShortVersionString raw "$bundle/Contents/Info.plist")" = "$version" ]]
    [[ -s "$bundle/Contents/Resources/Ledge.icns" && -x "$bundle/Contents/MacOS/Ledge" ]]
    local archs="$(xcrun lipo -archs "$bundle/Contents/MacOS/Ledge")"
    [[ "$archs" = "arm64 x86_64" || "$archs" = "x86_64 arm64" ]]
    local cpu declared compiled
    for cpu in arm64 x86_64; do
        declared=$(plutil -extract "LSMinimumSystemVersionByArchitecture.$cpu" raw "$bundle/Contents/Info.plist")
        compiled=$(xcrun vtool -arch "$cpu" -show-build "$bundle/Contents/MacOS/Ledge" | awk '$1=="minos"{print $2}')
        [[ "$compiled" == "$declared" ]] || {
            echo "$cpu requires macOS $compiled, Info.plist declares $declared" >&2
            return 1
        }
    done
    local framework="$bundle/Contents/Frameworks/Sparkle.framework"
    for part in Sparkle Autoupdate Updater.app/Contents/MacOS/Updater; do
        archs=$(xcrun lipo -archs "$framework/$part")
        [[ "$archs" = "arm64 x86_64" || "$archs" = "x86_64 arm64" ]]
    done
    [[ -x "$framework/Autoupdate" && -d "$framework/Updater.app" && ! -e "$framework/XPCServices" ]]
    [[ -s "$bundle/Contents/Resources/Sparkle-LICENSE" ]]
    cmp "$bundle/Contents/Resources/LICENSE" LICENSE
    local asset
    for asset in Trackpad.svg LeckerliOne-Regular.ttf OFL.txt; do
        cmp "$bundle/Contents/Resources/$asset" "Resources/$asset"
    done
    diff --no-dereference -qr "$app" "$bundle"
}
(cd "$folder" && shasum -a 256 -c SHA256SUMS)
check_bundle "$app"
ditto -x -k "$folder/Ledge-$version-universal.zip" "$tmp/unpacked"
check_bundle "$tmp/unpacked/Ledge.app"
hdiutil verify "$dmg" -quiet
hdiutil attach "$dmg" -readonly -nobrowse -noautoopen -mountpoint "$mount" -quiet
[[ "$(readlink "$mount/Applications")" = /Applications ]]
check_bundle "$mount/Ledge.app"
echo "Verified Ledge $version in the app, ZIP and mounted DMG."
