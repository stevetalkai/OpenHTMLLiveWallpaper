# HTML Live Wallpaper Engine

[简体中文](README.zh-CN.md) · [Downloads](https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest) · [24-second demo](README.md#watch-the-24-second-walkthrough) · [Build from source](docs/Build.md)

Use your AI assistant to turn an image into an animated webpage. Set the same `wallpaper.html` file as your wallpaper on macOS, Windows or Android. The app works offline and never asks for an account or uploads your image.

<picture>
  <source media="(max-width: 740px) and (prefers-reduced-motion: reduce)" srcset="docs/flow/en-mobile-still.webp">
  <source media="(prefers-reduced-motion: reduce)" srcset="docs/flow/en-wide-still.webp">
  <source media="(max-width: 740px)" srcset="docs/flow/en-mobile.webp">
  <img src="docs/flow/en-wide.webp" width="100%" alt="Start with a still image, turn it into an animated HTML file with an AI assistant, then set it as your wallpaper in the app.">
</picture>

## Watch the 24-second walkthrough

<picture>
  <source media="(prefers-reduced-motion: reduce)" srcset="examples/winter-lake/winter-lake.jpg">
  <img src="docs/winter-lake-en.webp" width="100%" alt="Five steps from a still landscape to a live desktop. Send the image and prompt to an AI assistant, preview the result, select wallpaper.html in the app and apply it to see snowfall, chimney smoke and reflections.">
</picture>

<p align="center">
  <a href="https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest/download/OpenHTMLLiveWallpaper-macOS.dmg"><img src="docs/download/macos.svg" width="238" alt="Download macOS 13+ DMG"></a>
  <a href="https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest/download/OpenHTMLLiveWallpaper-win-x64.exe"><img src="docs/download/windows.svg" width="238" alt="Download Windows 11 · x64 EXE"></a>
  <a href="https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest/download/OpenHTMLLiveWallpaper-android.apk"><img src="docs/download/android.svg" width="238" alt="Download Android 8.0+ APK"></a>
</p>

For Windows on ARM, including Snapdragon PCs, download the [ARM64 EXE](https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest/download/OpenHTMLLiveWallpaper-win-arm64.exe).

The walkthrough uses the Mac app window with an illustrative chat and desktop. Use any AI assistant you like.

1. **Start with a still image.** Choose your own photo or download [Winter Lake](examples/winter-lake/winter-lake.jpg). Send the image and [this prompt](shared/prompt-en.txt) to an AI assistant that can create files.
2. **Make an animated webpage.** Ask the assistant to embed the image and animation in one `wallpaper.html` file. Open it offline in a browser to check that the image loads and the animation plays.
3. **Apply the wallpaper.** In the app, select **Import…**, open the file and click **Set as wallpaper**. On Android, confirm the first change in the system preview.

**Try Winter Lake now.** Open [wallpaper.html](examples/winter-lake/wallpaper.html) and click **Download raw file** at the top right. The image is already embedded, so you can skip to step 3.

<details>
<summary>Get the still image and AI prompt</summary>

Send [the Winter Lake image](examples/winter-lake/winter-lake.jpg) and this prompt to your AI assistant.

> Add falling snow, chimney smoke and shimmering reflections on the lake. Keep the mountains and cabin still. Return one offline file named wallpaper.html. Embed the image, styles and scripts. Support portrait and landscape and keep the result under 16 MiB.

</details>

## Download

| System | Package | Installation |
| --- | --- | --- |
| macOS 13+ · Apple silicon and Intel | [ZIP](https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest/download/OpenHTMLLiveWallpaper-macOS.zip) · [DMG](https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest/download/OpenHTMLLiveWallpaper-macOS.dmg) | Extract the ZIP or open the disk image and drag the app to Applications. The app in both packages is signed and notarized. The disk image itself is signed only. |
| Windows 11 · Intel and AMD | [x64 EXE](https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest/download/OpenHTMLLiveWallpaper-win-x64.exe) | Save and run the portable executable. |
| Windows 11 · ARM PCs | [ARM64 EXE](https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest/download/OpenHTMLLiveWallpaper-win-arm64.exe) | Use this build for ARM-based Windows PCs. |
| Android 8+ · devices with live wallpaper support | [APK](https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest/download/OpenHTMLLiveWallpaper-android.apk) | Install the signed APK, then confirm the wallpaper in Android’s preview. |

On Windows, the .NET runtime is included. The app uses [Microsoft Edge WebView2 Runtime](https://developer.microsoft.com/microsoft-edge/webview2/). The EXEs do not have a Windows publisher signature. Check the [SHA-256 checksums](https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest/download/SHA256SUMS.txt) before running downloaded files.

## Three ways to import

Click **Import…**. On macOS select the file or folder directly. On Windows and Android choose the source type first.

- **HTML file** for a self-contained page. This option never reads neighboring files.
- **Wallpaper folder** for a project with separate assets. Select a dedicated directory containing `wallpaper.html` or `index.html`. The page can reference `stars.js` and `css/sky.css`, and the stylesheet can use `../images/hills.svg`.
- **ZIP archive** for a complete project, optionally inside a wrapper directory. Try [Sunrise ZIP](https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest/download/sunrise.zip) or inspect its [source folder](examples/sunrise/).

Only import trusted projects. The app copies supported assets inside the selected folder, so keep private files out. Limit the content to 16 MiB, the ZIP to 24 MiB, and the tree to 1,024 entries and 24 levels. The shallowest entry wins, with `wallpaper.html` preferred in the same folder. Select one project if multiple folders contain entries at the same level. Use UTF-8 and case-sensitive relative paths. Ordinary scripts, stylesheets, images, fonts and local relative `fetch` calls are supported. Network resources, files outside the import, module imports and arbitrary dynamic URL loading are unsupported.

## Try the built-in Lunar Tide sample

1. Download [wallpaper.html](https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest/download/wallpaper.html) or use the built-in **Lunar Tide** sample.
2. Select **Import…**, then pick your file. Try tapping the water in the preview.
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
- Test in an empty folder with networking off. For separate assets, import the folder or ZIP instead.
- Adapt to portrait and landscape screens. Use `requestAnimationFrame`. Optional pause and frame-rate controls are described in the [creator guide](docs/Creating.md).
- Only import trusted files. HTML can run code. The player uses a restricted iframe and blocks external resources. Complex or faulty scripts can still consume CPU and memory. There is no built-in AI service or automatic upload.

## Source and license

The three native apps share the [offline player](shared/player.html) and [example](shared/wallpaper.html). See [build and test instructions](docs/Build.md) for each platform.

The project and original example are released under the [MIT License](LICENSE). Third-party components retain their own terms. See [notices](docs/ThirdParty.md).
