#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
: "${ANDROID_HOME:?Set ANDROID_HOME}"
: "${KEYSTORE:?Set KEYSTORE to the path to a private Android release keystore}"
: "${PASSWORD_FILE:?Set PASSWORD_FILE to the path to the keystore password file}"
bin="$ANDROID_HOME/build-tools/${BUILD_TOOLS:-35.0.0}"
apk=dist/OpenHTMLLiveWallpaper-android.apk
mkdir -p dist build
"$bin/zipalign" -f -P 16 4 android/app/build/outputs/apk/release/app-release-unsigned.apk build/aligned.apk
"$bin/apksigner" sign --ks "$KEYSTORE" --ks-pass "file:$PASSWORD_FILE" --out "$apk" build/aligned.apk
"$bin/zipalign" -c -P 16 4 "$apk"
"$bin/apksigner" verify --verbose --print-certs "$apk"
