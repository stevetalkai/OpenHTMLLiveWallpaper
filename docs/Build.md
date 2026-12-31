# Build and test

Clone the whole repository. Start each code block in its root. All three projects package the same files from `shared/`. No private server, paid API or original developer credentials are needed for development builds.

## Shared checks

Python 3.10+ and Node.js 20+ run the offline consistency checks.

```sh
python3 tools/check.py
```

## macOS

Use a Mac with Xcode and XcodeGen. The app targets macOS 13 and later. The test bundle requires macOS 14 or later. The checked-in project definition is `macOS/project.yml`. Regenerate the Xcode project after adding files. Local ad-hoc builds use a separate bundle ID ending in `.local`. This keeps the test wallpaper, preferences and sandbox separate from the signed release. If you previously ran a local build from the 1.0.0 tag, macOS may ask whether the signed app can access that build’s data.

```sh
cd macOS
xcodegen generate
xcodebuild -project OpenHTMLLiveWallpaper.xcodeproj -scheme OpenHTMLLiveWallpaper \
  -configuration Debug -destination 'platform=macOS' -derivedDataPath ../build/mac build
open ../build/mac/Build/Products/Debug/OpenHTMLLiveWallpaper.app
```

Quit the app before running tests. Use an unlocked graphical session. The tests briefly display a normal preview window and a temporary wallpaper layer, then close both. They exercise animation, pause, missing assets, file validation, persistence and rollback after a failed write.

```sh
cd macOS
xcodegen generate
xcodebuild -project OpenHTMLLiveWallpaper.xcodeproj -scheme OpenHTMLLiveWallpaper \
  -configuration Debug -destination 'platform=macOS' -derivedDataPath ../build/mac test
```

For distribution under your own identity, set `DEVELOPMENT_TEAM` and `SIGN_IDENTITY` in the shell. Set `APP_BUNDLE_ID` to your own bundle identifier when publishing a fork. The Xcode account must have permission to notarize apps for that team.

```sh
tools/mac-archive.sh
tools/mac-notarize.sh submit
# After Apple finishes processing the archive
tools/mac-notarize.sh export
tools/mac-package.sh
```

The final step packages the exported, stapled application in a disk image and a ZIP. The disk image is signed separately when a signing identity is supplied. The notarization ticket belongs to the app.

To check a published version, start **Manual macOS release check** in GitHub Actions and enter its tag (for example, `v1.0.0`). This opt-in test downloads the ZIP and DMG on fresh Intel and Apple silicon runners, verifies both copies, opens each app in an ordinary window and closes it. The playback tests above cover file import and rendering.

## Windows

Use the .NET 10 SDK, PowerShell and Windows 11 with Microsoft Edge WebView2 Runtime. The build downloads the WebView2 SDK from NuGet. Publishing produces a single executable per architecture. This does not include a commercial signing certificate.

```powershell
dotnet run --project windows/OpenHTMLLiveWallpaper.csproj -c Release
./tools/windows-publish.ps1 -Platform win-x64
./tools/windows-publish.ps1 -Platform win-arm64
```

On a Windows x64 machine, close the app and run the first command below to check file copying, offline rendering, changing pixels, pause and missing-image handling. The optional second command briefly attaches the demo behind Explorer icons, then removes it. Pass `-File` to test another build.

```powershell
./tools/windows-check.ps1
./tools/windows-check.ps1 -CheckDesktop
```

The desktop layer uses Explorer's WorkerW or raised desktop layout. Windows shell updates and third-party shells can affect compatibility. The app leaves the original wallpaper setting unchanged.

## Android

Use a JDK compatible with Gradle 9.1, such as JDK 17 or 21. Set `ANDROID_HOME` to an SDK with platform 35 and build-tools 35.0.0. Use Android Studio or the included Gradle wrapper.

```sh
cd android
./gradlew :app:assembleDebug
adb install -r app/build/outputs/apk/debug/app-debug.apk
```

For a release, run the following from the repository root. Set `KEYSTORE` and `PASSWORD_FILE` to paths outside the repository. The signing script expects a single-key keystore with matching key and store passwords. Keep the same key for future updates.

```sh
./android/gradlew -p android :app:assembleRelease
tools/android-sign.sh
```

Use a test device or a dedicated emulator that supports live wallpapers. Copy `shared/wallpaper.html` to Downloads. Import it, cancel the system preview, then apply it again and confirm. Check the launcher, switch to another app and return, and test the copy after moving the original. Test with a missing image, a second custom file and a long filename. Never use a personal device for a destructive reset.

## Architecture

- `shared/player.html` wraps the selected document in a sandboxed frame. The native host supplies file bytes, never the selected folder or a public URL. On Android and Windows a synthetic address under `.invalid` is intercepted in memory.
- `macOS/Sources` uses AppKit desktop windows, SwiftUI and a nonpersistent WebKit view. The network-client entitlement allows WebKit helper processes to start. The host installs a URL blocking rule before loading artwork.
- `windows` uses Windows Forms and WebView2. A dedicated WebView2 profile isolates the player from the user's browser.
- `android/app` uses the Android file picker and a wallpaper service. A virtual display renders the webpage to the wallpaper surface. The manifest requests no internet or storage permissions.
