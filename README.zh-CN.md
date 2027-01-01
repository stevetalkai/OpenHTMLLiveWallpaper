# HTML 动态壁纸

[English](README.md) · [下载最新版](https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest) · [24 秒演示](README.zh-CN.md#24-秒操作演示) · [编译和测试](docs/Build.md)

用 AI 助手把一张图片做成会动的网页，再用本应用把它设为壁纸。Mac、Windows 和安卓都能播放同一个 `wallpaper.html` 文件。应用无需注册，也不会上传图片。

<picture>
  <source media="(max-width: 740px) and (prefers-reduced-motion: reduce)" srcset="docs/flow/zh-mobile-still.webp">
  <source media="(prefers-reduced-motion: reduce)" srcset="docs/flow/zh-wide-still.webp">
  <source media="(max-width: 740px)" srcset="docs/flow/zh-mobile.webp">
  <img src="docs/flow/zh-wide.webp" width="100%" alt="从静态图片到动态壁纸。把照片和提示词交给 AI，生成一个离线网页，在应用里选中它并设为壁纸。">
</picture>

## 24 秒操作演示

<picture>
  <source media="(prefers-reduced-motion: reduce)" srcset="examples/winter-lake/winter-lake.jpg">
  <img src="docs/winter-lake-zh.webp" width="100%" alt="从一张风景图到动态桌面的五步演示。把图片和提示词发给 AI，预览生成的网页，在应用中选择 wallpaper.html 并设为壁纸，最后看到落雪、炊烟和湖光。">
</picture>

<p align="center">
  <a href="https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest/download/OpenHTMLLiveWallpaper-macOS.dmg"><img src="docs/download/macos.svg" width="238" alt="下载 macOS 13+ DMG"></a>
  <a href="https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest/download/OpenHTMLLiveWallpaper-win-x64.exe"><img src="docs/download/windows.svg" width="238" alt="下载 Windows 11 · x64 EXE"></a>
  <a href="https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest/download/OpenHTMLLiveWallpaper-android.apk"><img src="docs/download/android.svg" width="238" alt="下载 Android 8.0+ APK"></a>
</p>

使用骁龙等 ARM 芯片的 Windows 电脑，请下载 [ARM64 版 EXE](https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest/download/OpenHTMLLiveWallpaper-win-arm64.exe)。

演示使用 Mac 版应用窗口，AI 对话和桌面布局为示意。你可以选用自己的 AI 助手。

1. **准备静态图。** 选一张自己的照片，或下载[《冬湖》原图](examples/winter-lake/winter-lake.jpg)。把图片和[提示词](shared/prompt-zh.txt)一起发给能生成文件的 AI 助手。
2. **生成会动的 HTML。** 让 AI 把图片和动画放进同一个 `wallpaper.html` 文件。断网后用浏览器打开，确认图片能显示、动画能播放。
3. **设为动态壁纸。** 在应用里点「选择 HTML」，打开这个文件，预览后点「设为壁纸」。安卓首次设置时还需在系统预览页确认。

**直接试用《冬湖》**　打开 [wallpaper.html 文件页](examples/winter-lake/wallpaper.html)，点右上角的下载图标。原图已嵌入文件，保存后直接做第 3 步。

<details>
<summary>查看原图和演示里的 AI 提示词</summary>

可以把这段提示词和[《冬湖》原图](examples/winter-lake/winter-lake.jpg)一起发给 AI。

> 让雪花飘落，炊烟缓缓升起，湖面灯光随水波闪动。保持山和小屋不动，生成一个能离线播放的 wallpaper.html。请把原图、样式和脚本全部嵌入文件，适配横屏和竖屏，文件不超过 16 MiB。

</details>

## 下载安装

| 平台 | 下载 | 使用方法 |
| --- | --- | --- |
| macOS 13 及以上，支持苹果芯片和 Intel | [ZIP 压缩包](https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest/download/OpenHTMLLiveWallpaper-macOS.zip) · [DMG 安装包](https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest/download/OpenHTMLLiveWallpaper-macOS.dmg) | 解压或打开镜像，将应用拖到「应用程序」。两个包里的应用都已签名并通过 Apple 公证。DMG 镜像本身仅签名。 |
| Windows 11，Intel 或 AMD 电脑 | [下载 x64 EXE](https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest/download/OpenHTMLLiveWallpaper-win-x64.exe) | 保存后直接运行。 |
| Windows 11，使用 ARM 芯片的电脑 | [下载 ARM64 EXE](https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest/download/OpenHTMLLiveWallpaper-win-arm64.exe) | 例如使用骁龙芯片的 Windows 电脑。 |
| 安卓 8.0 及以上，系统需支持动态壁纸 | [下载 APK](https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest/download/OpenHTMLLiveWallpaper-android.apk) | 安装后，首次设置时在系统预览页确认。 |

Windows 版已包含 .NET 运行环境，显示网页需要微软的 [WebView2 运行时](https://developer.microsoft.com/microsoft-edge/webview2/)。Windows 版没有发行者数字签名，系统可能显示提示。请从项目发布页下载，并核对[文件校验值](https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest/download/SHA256SUMS.txt)。

## 试用内置示例《月潮》

1. 下载[示例文件 wallpaper.html](https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest/download/wallpaper.html)，也可以直接使用内置的《月潮》。
2. 打开应用，点「选择 HTML」，找到下载的文件。试试在预览里点击水面。
3. 点「设为壁纸」。在安卓上，第一次使用还要在系统预览页确认。

**电脑上**，关闭控制窗口后壁纸继续运行。在 Mac 菜单栏或 Windows 系统托盘里可重新打开窗口、停止播放或退出。退出应用会恢复原桌面。为了保留桌面图标的正常操作，鼠标互动仅在预览中生效。

**安卓上**，系统会负责播放动态壁纸，关闭预览界面不影响桌面。切换回普通壁纸请使用系统壁纸设置。

<details>
<summary>查看内置示例《月潮》和安卓版界面</summary>

<p align="center">
  <img src="docs/lunar-tide.png" width="65%" alt="内置示例《月潮》，山间月光映在湖面上">
  <img src="docs/android.png" width="16.4%" alt="安卓预览和设置壁纸界面">
</p>

</details>

应用会复制最后一次应用的自制文件。移动或删除原文件不会影响已保存的副本。再次应用另一份自制文件会替换这个副本，请自行保留原稿。

## 用一张照片做动态壁纸

点「复制 AI 提示词」，将提示词和自己有权使用的图片交给能看图、能生成文件的 AI 工具。可以加一句「只让湖面的倒影轻轻起伏，山、岸线和房屋都保持静止」。请它直接交付一个完整的 `wallpaper.html` 文件。也可以直接复制[中文提示词](shared/prompt-zh.txt)或[英文提示词](shared/prompt-en.txt)。

想先用自己的照片试试，可以让 AI 助手套用[萤火虫模板](docs/Creating.md)。制作说明里也写了如何把缺失的原图嵌入网页。

- 使用 UTF-8 编码，文件后缀为 `.html` 或 `.htm`，最大 16 MiB。把图片、脚本和样式全部嵌入同一个网页。
- 把文件单独放进空文件夹，断网后用浏览器打开。如果图片缺失，让 AI 将实际图片数据嵌入网页。应用不会读取相邻文件或加载网络素材。
- 只导入可信的文件。网页脚本会在受限制的页面里运行，复杂或出错的脚本仍可能让设备发热或卡顿。应用不自带 AI 服务，也不会自动上传图片。
- 更多创作细节见[制作说明](docs/Creating.md)。应用源码与原创示例采用 [MIT 许可证](LICENSE)，第三方组件见[相关声明](docs/ThirdParty.md)。
