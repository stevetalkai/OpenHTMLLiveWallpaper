#!/bin/bash
# Xcode must be signed into the Developer ID team. Never commit credentials.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${DEVELOPMENT_TEAM:?Set DEVELOPMENT_TEAM}"
[[ "$DEVELOPMENT_TEAM" =~ ^[0-9A-Z]{10}$ ]] || exit 2
case "${1:-}" in
  submit)
    cat > build/Notarize.plist <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>method</key><string>developer-id</string>
<key>teamID</key><string>$DEVELOPMENT_TEAM</string>
<key>destination</key><string>upload</string>
<key>signingStyle</key><string>manual</string>
<key>signingCertificate</key><string>Developer ID Application</string>
<key>manageAppVersionAndBuildNumber</key><false/>
</dict></plist>
PLIST
    xcodebuild -exportArchive -archivePath build/Live.xcarchive -exportOptionsPlist build/Notarize.plist -exportPath build/notary-export
    ;;
  export)
    xcodebuild -exportNotarizedApp -archivePath build/Live.xcarchive -exportPath build/stapled
    xcrun stapler validate build/stapled/OpenHTMLLiveWallpaper.app
    ;;
  *) echo 'Usage: tools/mac-notarize.sh submit|export' >&2; exit 2 ;;
esac
