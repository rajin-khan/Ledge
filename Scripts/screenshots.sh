#!/bin/zsh
set -euo pipefail
cd "${0:A:h}/.."
Scripts/build.sh screenshots
mkdir -p Docs/Images
.build/screenshots/Ledge.app/Contents/MacOS/Ledge --preview "$PWD/.build/screenshots"
for pair in 1:Edges 2:Corners 3:Windows 4:General; do
    cp ".build/screenshots/settings-${pair%:*}.png" "Docs/Images/${pair#*:}.png"
done
