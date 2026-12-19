#!/bin/zsh
# Local builds use ad hoc signatures. Only --notarize contacts Apple.
set -euo pipefail
cd "${0:A:h}/.."
version=$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)
[[ "$version" =~ '^[0-9]+\.[0-9]+\.[0-9]+$' ]] || exit 2
mode=${1:-local}
case "$mode" in
    local) export SIGN_IDENTITY=- ;;
    --notarize)
        [[ "${SIGN_IDENTITY:-}" = 'Developer ID Application:'* && -n "${NOTARY_PROFILE:-}" ]] || {
            echo "Set SIGN_IDENTITY to a Developer ID Application identity and NOTARY_PROFILE to a Keychain profile." >&2
            exit 2
        } ;;
    *) echo "Usage: $0 [--notarize]" >&2; exit 2 ;;
esac
Scripts/test.sh
Scripts/build.sh universal
stage=$(mktemp -d "$PWD/.build/package.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
name="Ledge-$version"
out="$stage/$name"
app="$out/Ledge.app"
dmg="$out/$name-universal.dmg"
zip="$out/$name-universal.zip"
mkdir -p "$out" "$stage/image" dist
ditto --norsrc --noextattr .build/universal/Ledge.app "$app"
notarize() {
    xcrun notarytool submit "$1" --keychain-profile "$NOTARY_PROFILE" --wait
    xcrun stapler staple "$2"
    xcrun stapler validate "$2"
}
if [[ "$mode" = --notarize ]]; then
    ditto -c -k --keepParent "$app" "$stage/submit.zip"
    notarize "$stage/submit.zip" "$app"
fi
if [[ "$mode" = --notarize ]]; then
    ditto -c -k --sequesterRsrc --keepParent "$app" "$zip"
else
    ditto -c -k --norsrc --noextattr --noacl --keepParent "$app" "$zip"
fi
ditto "$app" "$stage/image/Ledge.app"
ln -s /Applications "$stage/image/Applications"
hdiutil create -quiet -volname Ledge -fs HFS+ -format UDZO -imagekey zlib-level=9 -srcfolder "$stage/image" "$dmg"
if [[ "$mode" = --notarize ]]; then
    codesign --timestamp --sign "$SIGN_IDENTITY" "$dmg"
    notarize "$dmg" "$dmg"
    spctl --assess --type execute --verbose "$app"
fi
(cd "$out" && shasum -a 256 "$name-universal.dmg" "$name-universal.zip" > SHA256SUMS)
if [[ -e "dist/$name" ]]; then
    [[ -f "dist/$name/SHA256SUMS" ]] || exit 1
    # Preserve an existing release in case a developer packages the same version twice.
    mv "dist/$name" ".build/$name-previous-${stage:t}"
fi
mv "$out" dist/
Scripts/verify.sh
