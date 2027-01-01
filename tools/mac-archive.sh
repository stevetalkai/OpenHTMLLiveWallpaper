#!/bin/bash
# Supply a Developer ID Application identity and the corresponding team at release time.
set -euo pipefail
cd "$(dirname "$0")/../macOS"
: "${DEVELOPMENT_TEAM:?Set DEVELOPMENT_TEAM}"
: "${SIGN_IDENTITY:?Set SIGN_IDENTITY}"
xcodegen generate
xcodebuild -project OpenHTMLLiveWallpaper.xcodeproj -scheme OpenHTMLLiveWallpaper \
  -configuration Release -destination 'generic/platform=macOS' \
  -derivedDataPath ../build/mac-release -archivePath ../build/Live.xcarchive \
  LIVE_BUNDLE_ID="${APP_BUNDLE_ID:-io.github.stevetalkai.livewallpaper}" \
  LIVE_TEAM="$DEVELOPMENT_TEAM" LIVE_IDENTITY="$SIGN_IDENTITY" \
  'ARCHS=arm64 x86_64' ONLY_ACTIVE_ARCH=NO 'OTHER_CODE_SIGN_FLAGS=--timestamp' archive
