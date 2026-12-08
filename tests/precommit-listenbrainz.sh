#!/bin/bash
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
git diff --check
/usr/bin/plutil -lint Ongakukiroku/Info.plist
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
xcrun clang -fobjc-arc -framework Foundation -F Ongakukiroku -I Ongakukiroku tests/listenbrainz_compatible.m -o "$work/test"
"$work/test"
xcodebuild -scheme OngakuKiroku -configuration Debug -derivedDataPath "$HOME/OngakuKiroku-build" CODE_SIGNING_ALLOWED=NO ARCHS=x86_64 ONLY_ACTIVE_ARCH=YES build
printf '\nPASS: source checks, unit tests and Debug build\n'
