#!/bin/zsh
set -euo pipefail
cd "${0:A:h}/.."
version=2.9.6
sha=52bf9e88cdd972fc0c81501377a880e90d47031bd8ca5462488f843e2609e192
cache="$PWD/.build/sparkle-$version"
mkdir -p "$cache"
archive="$cache/archive.tar.xz"
if [[ ! -f "$archive" ]]; then
    tmp=$(mktemp "$cache/archive.XXXXXXXX")
    trap 'rm -f "$tmp"' EXIT
    curl --fail --silent --show-error --location --proto '=https' --retry 3 \
        "https://github.com/sparkle-project/Sparkle/releases/download/$version/Sparkle-$version.tar.xz" -o "$tmp"
    echo "$sha  $tmp" | shasum -a 256 -c - >&2
    mv "$tmp" "$archive"
fi
echo "$sha  $archive" | shasum -a 256 -c - >&2
tar -xf "$archive" -C "$cache" Sparkle.framework bin LICENSE
echo "$cache"
