# Open HTML Live Wallpaper

[简体中文](README.zh-CN.md) · [Downloads](https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest) · [Build from source](docs/Build.md)

Turn one local `wallpaper.html` into a live wallpaper on macOS, Windows or Android. Preview it before applying it. The same file works across all three apps, with no account or wallpaper server.

<picture>
  <source media="(prefers-reduced-motion: reduce)" srcset="examples/winter-lake/winter-lake.jpg">
  <img src="docs/winter-lake-en.webp" width="100%" alt="Five steps from a still landscape to a live desktop. Send the image and prompt to an AI assistant, preview the result, select wallpaper.html in the app and apply it to see snowfall, chimney smoke and reflections.">
</picture>

**Try Winter Lake from the demo.** [Open wallpaper.html](examples/winter-lake/wallpaper.html), click **Download raw file** at the top right, then select **Choose HTML** in the app. The image is embedded in the file.

<details>
<summary>Get the still image and AI prompt</summary>

Give [the Winter Lake image](examples/winter-lake/winter-lake.jpg) or your own picture to an AI assistant that can create files.

> Add falling snow, chimney smoke and shimmering reflections on the lake. Keep the mountains and cabin still. Return one offline file named wallpaper.html. Embed the image, styles and scripts. Support portrait and landscape and keep the result under 16 MiB.

The chat is an example. Use any assistant you like. The app never uploads your picture. The walkthrough shows the Mac app window on an illustrated desktop. Your desktop layout may differ.

</details>

## Download

| System | Package | Installation |
| --- | --- | --- |
| macOS 13+ · Apple silicon and Intel | [ZIP](https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest/download/OpenHTMLLiveWallpaper-macOS.zip) · [DMG](https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest/download/OpenHTMLLiveWallpaper-macOS.dmg) | Extract the ZIP or open the disk image and drag the app to Applications. The app in both packages is signed and notarized. The disk image itself is signed only. |
| Windows 11 · Intel and AMD | [x64 EXE](https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest/download/OpenHTMLLiveWallpaper-win-x64.exe) | Save and run the portable executable. |
| Windows 11 · ARM PCs | [ARM64 EXE](https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest/download/OpenHTMLLiveWallpaper-win-arm64.exe) | Use this build for ARM-based Windows PCs. |
| Android 8+ · devices with live wallpaper support | [APK](https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest/download/OpenHTMLLiveWallpaper-android.apk) | Install the signed APK, then confirm the wallpaper in Android’s preview. |

On Windows, the .NET runtime is included. The app uses [Microsoft Edge WebView2 Runtime](https://developer.microsoft.com/microsoft-edge/webview2/). The EXEs do not have a Windows publisher signature. Check the [SHA-256 checksums](https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest/download/SHA256SUMS.txt) before running downloaded files.

## Try it

1. Download [wallpaper.html](https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest/download/wallpaper.html) or use the built-in **Lunar Tide** sample.
2. Select **Choose HTML**, then pick your file. Try tapping the water in the preview.
3. Select **Set as wallpaper**. On Android, confirm the first change in the system picker.

On a computer, the animation runs while the app is open. Close the window to leave playback running. Use the menu bar or system tray to reopen it, stop playback or quit. Desktop clicks go to your icons. On Android, the system wallpaper service keeps playing when the preview closes.

The app keeps a private copy of the last applied import. You can move the original. Applying another imported file replaces that copy. Keep your original files if you want to switch between multiple designs.

<details>
<summary>See the built-in Lunar Tide sample and Android app</summary>

<p align="center">
  <img src="docs/lunar-tide.png" width="65%" alt="Lunar Tide, the bundled animation with mountains and moonlight on the water">
  <img src="docs/android.png" width="16.4%" alt="Android preview, with Choose HTML and Set as wallpaper">
</p>

</details>

## Make your own with AI

Choose **Copy AI prompt** and give the prompt plus your own image to a coding assistant that can return files. Ask for subtle, local motion, such as reflections moving inside a lake while the shoreline stays still. Your image goes only to the tool you choose. [English prompt](shared/prompt-en.txt) · [中文提示词](shared/prompt-zh.txt)

Try your own photo with the [fireflies template and embedding guide](docs/Creating.md).

- Use one UTF-8 `.html` or `.htm` file up to 16 MiB. Embed images as data URLs. Inline the styles and scripts.
- Test in an empty folder with networking off. Links to neighboring files or remote resources do not work in the player.
- Adapt to portrait and landscape screens. Use `requestAnimationFrame`. Optional pause and frame-rate controls are described in the [creator guide](docs/Creating.md).
- Only import trusted files. HTML can run code. The player uses a restricted iframe and blocks external resources. Complex or faulty scripts can still consume CPU and memory. There is no built-in AI service or automatic upload.

## Source and license

The three native apps share the [offline player](shared/player.html) and [example](shared/wallpaper.html). See [build and test instructions](docs/Build.md) for each platform.

The project and original example are released under the [MIT License](LICENSE). Third-party components retain their own terms. See [notices](docs/ThirdParty.md).
