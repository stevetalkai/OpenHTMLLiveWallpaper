#!/bin/bash
# Package an app previously exported by Xcode after notarization.
set -euo pipefail
cd "$(dirname "$0")/.."
app=build/stapled/OpenHTMLLiveWallpaper.app
codesign --verify --deep --strict "$app"
xcrun stapler validate "$app"
mkdir -p dist
stage=$(mktemp -d "$PWD/build/install.XXXXXXXX")
trap 'rm -rf -- "$stage"' EXIT
ditto "$app" "$stage/HTML Live Wallpaper Engine.app"
ln -s /Applications "$stage/Applications"
cp LICENSE "$stage/LICENSE.txt"
image=dist/OpenHTMLLiveWallpaper-macOS.dmg
hdiutil create -volname 'HTML Live Wallpaper Engine' -srcfolder "$stage" -fs HFS+ -format UDZO -ov "$image"
if [[ -n "${SIGN_IDENTITY:-}" ]]; then
  codesign --sign "$SIGN_IDENTITY" --timestamp "$image"
  codesign --verify --verbose "$image"
fi
hdiutil verify "$image"
ditto -c -k --keepParent --sequesterRsrc "$stage/HTML Live Wallpaper Engine.app" dist/OpenHTMLLiveWallpaper-macOS.zip
