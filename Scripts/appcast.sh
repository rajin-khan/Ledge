#!/bin/zsh
# Sign the exact ZIP uploaded to GitHub. Keep signing credentials in Keychain.
set -euo pipefail
cd "${0:A:h}/.."
plist=Resources/Info.plist
version=$(plutil -extract CFBundleShortVersionString raw "$plist")
build=$(plutil -extract CFBundleVersion raw "$plist")
minimum=$(plutil -extract LSMinimumSystemVersion raw "$plist")
account=$(plutil -extract CFBundleIdentifier raw "$plist")
public=$(plutil -extract SUPublicEDKey raw "$plist")
zip="Ledge-$version-universal.zip"
dir="dist/Ledge-$version"
[[ "$version" =~ '^[0-9]+\.[0-9]+\.[0-9]+$' && "$build" =~ '^[0-9]+$' ]] || exit 1
cmp "$plist" "$dir/Ledge.app/Contents/Info.plist"
Scripts/verify.sh
tools="$(Scripts/sparkle.sh)/bin"
if [[ "$("$tools/generate_keys" --account "$account" -p)" != "$public" ]]; then
    echo "The Keychain signing key does not match SUPublicEDKey." >&2
    exit 1
fi
args=(--account "$account")
signature=$("$tools/sign_update" "${args[@]}" -p "$dir/$zip")
"$tools/sign_update" "${args[@]}" --verify "$dir/$zip" "$signature"
length=$(stat -f %z "$dir/$zip")
notes=$(awk -v version="$version" '/^## / { if (show) exit; show=($2 == version); next } show && /^- / {print substr($0, 3)}' CHANGELOG.md)
[[ -n "$notes" && "$notes" != *']]>'* ]] || { echo "Check the changelog entry for $version" >&2; exit 1; }
tmp=$(mktemp -d "$PWD/.build/feed.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
feed="$tmp/appcast.xml"
cat > "$feed" <<XML
<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel>
    <title>Ledge</title>
    <item>
      <title>Ledge $version</title>
      <sparkle:version>$build</sparkle:version>
      <sparkle:shortVersionString>$version</sparkle:shortVersionString>
      <sparkle:minimumSystemVersion>$minimum</sparkle:minimumSystemVersion>
      <description sparkle:format="plain-text"><![CDATA[$notes]]></description>
      <enclosure url="https://github.com/rajin-khan/Ledge/releases/download/v$version/$zip"
        type="application/octet-stream" length="$length" sparkle:edSignature="$signature"/>
    </item>
  </channel>
</rss>
XML
xmllint --noout "$feed"
"$tools/sign_update" "${args[@]}" "$feed"
"$tools/sign_update" "${args[@]}" --verify "$feed"
mv "$feed" site/appcast.xml
