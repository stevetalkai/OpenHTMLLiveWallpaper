# 用一份 HTML 文件制作壁纸 · Creating a wallpaper

把[中文提示词](../shared/prompt-zh.txt)或[英文提示词](../shared/prompt-en.txt)和原图交给自己的 AI 工具。要求交付一个可以直接打开的文件。参考[完整示例《月潮》](../shared/wallpaper.html)。

## 多文件壁纸 · Folder and ZIP imports

打开「导入壁纸…」。在 Mac 上直接选择文件或文件夹，在 Windows 和 Android 上先选类型。

- **HTML 文件**适合所有图片、样式和脚本都嵌在网页里的作品。单独选择文件时不会读取旁边的文件。
- **壁纸文件夹**适合把图片和脚本分开存放的作品。选择专用文件夹，入口页用 `wallpaper.html` 或 `index.html`。可引用同目录的 `stars.js`、子目录的 `css/sky.css`，样式表也可以用 `../images/hills.svg`。
- **ZIP 压缩包**可以直接导入，允许多包一层目录。试试[《日出》ZIP 示例](https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest/download/sunrise.zip)或查看[文件夹结构](../examples/sunrise/)。

只导入可信的作品。应用会复制所选目录中支持的资源，请勿选择包含私人文件的目录。资源合计最多 16 MiB，ZIP 文件最大 24 MiB，最多 1024 项、24 层。优先使用最浅层的入口，同目录下优先使用 `wallpaper.html`。如果多个同层文件夹都有入口，请单独导入其中一个。使用 UTF-8 和相对路径，区分大小写。页面无法访问导入范围以外的文件或网络。支持普通脚本、图片、字体、样式表和相对路径的本地 `fetch`，不支持依赖服务器、模块导入或运行时生成任意资源路径的完整网站。

Click **Import…**. On macOS select the file or folder directly. On Windows and Android choose the source type first.

- **HTML file** for a self-contained page. This option never reads neighboring files.
- **Wallpaper folder** for a project with separate assets. Select a dedicated directory containing `wallpaper.html` or `index.html`. The page can reference `stars.js` and `css/sky.css`, and the stylesheet can use `../images/hills.svg`.
- **ZIP archive** for a complete project, optionally inside a wrapper directory. Try [Sunrise ZIP](https://github.com/stevetalkai/OpenHTMLLiveWallpaper/releases/latest/download/sunrise.zip) or inspect its [source folder](../examples/sunrise/).

Only import trusted projects. The app copies supported assets inside the selected folder, so keep private files out. Limit the content to 16 MiB, the ZIP to 24 MiB, and the tree to 1,024 entries and 24 levels. The shallowest entry wins, with `wallpaper.html` preferred in the same folder. Select one project if multiple folders contain entries at the same level. Use UTF-8 and case-sensitive relative paths. Ordinary scripts, stylesheets, images, fonts and local relative `fetch` calls are supported. Network resources, files outside the import, module imports and arbitrary dynamic URL loading are unsupported.

## 单文件要求

- 单个 UTF-8 网页，后缀为 `.html` 或 `.htm`，上限为 16 MiB。宽屏和竖屏都要测试。
- 图片、字体使用内嵌数据，例如 `data:image/webp;base64,…`。样式和脚本直接写在文件里。引用本地路径、外部脚本库、网络接口或另一个网页都不能正常工作。
- 动画可以使用 Canvas、CSS 或 WebGL。保持主要景物不变，只在水面、灯光、云雾等局部区域绘制动画。手机屏幕较窄时，裁切要以主体为中心，避免直接拉伸。
- 用 `requestAnimationFrame` 安排绘制。一次只申请下一帧，按时间更新动作。页面恢复后限制第一帧的时间差，避免动作突然跳动。

## 用自己的照片试做萤火虫壁纸

把照片交给能读取本项目、运行 Python 3 的助手，复制以下请求，把 `lake.jpg` 换成照片的文件名。这个[示例模板](../examples/fireflies.template.html)会保持原图静止，在下半幅画面叠加缓慢飞动、明暗变化的萤火虫。

> 请在 OpenHTMLLiveWallpaper 项目根目录运行下面的命令。把生成的 wallpaper.html 发给我，我会在应用里点「导入壁纸…」导入它。

```sh
python3 tools/embed-image.py examples/fireflies.template.html lake.jpg
```

也可以先用仓库里的 `docs/lunar-tide.png` 代替 `lake.jpg`。只有输出文件 `wallpaper.html` 能直接导入，模板本身不含照片。

## AI 生成的网页缺图怎么办

如果网页引用了 `lake.jpg` 之类的文件，或者图片数据只有省略号，请把下面这段话发给能运行 Python 的 AI 助手。已经可以独立播放的文件不需要这一步。

> 请读取我提供的图片文件，把网页里用于显示原图的地址改成 `__WALLPAPER_IMAGE__`，只写一次。动画需要反复使用原图时，请复用同一个图片对象。把网页保存为 `scene.html`，在 OpenHTMLLiveWallpaper 项目根目录运行下面的命令，将 `lake.jpg` 换成我的实际文件名。检查生成的 `wallpaper.html`，单独放入空文件夹，断网打开并确认横屏和竖屏都能播放。只交付最终文件。

```sh
python3 tools/embed-image.py scene.html lake.jpg
```

[嵌入图片的脚本](../tools/embed-image.py)只使用 Python 3 自带的功能。图片可以是 JPEG、PNG 或 WebP，例如在模板中写 `<img id="photo" src="__WALLPAPER_IMAGE__" alt="">`。脚本遇到同名输出会停止，可在命令后加 `-o lake.html` 换名字。图片嵌入后通常会增大约三分之一，最终网页超过 16 MiB 时请先压缩图片。原图中的拍摄位置等信息会保留，公开作品前请自行清除不想分享的信息。

### Try the fireflies template with your own photo

Ask your coding assistant to run `python3 tools/embed-image.py examples/fireflies.template.html lake.jpg` from the project root with your own photo or the included `docs/lunar-tide.png`. Import the resulting `wallpaper.html` in the app. The [template](../examples/fireflies.template.html) keeps the photo still and adds flickering fireflies to the lower part of the scene.

### Embed a missing image

If a coding agent leaves a reference to a separate photo, ask it to put `__WALLPAPER_IMAGE__` in the source URL of a single image, reuse that image for the animation and run the command above with the real photo. The [Python 3 helper](../tools/embed-image.py) inserts the exact JPEG, PNG or WebP bytes, including metadata. Remove private location data first. It works offline, never executes the HTML, refuses to overwrite files and enforces the 16 MiB output limit. Pass `-o lake.html` to choose a different output. Test the final file by itself, offline, in portrait and landscape.

## Optional playback controls

The player embeds one UTF-8 HTML document in a sandboxed iframe without same-origin access. Use inline JavaScript and CSS. Embed images and fonts as data URLs. Avoid storage, network, workers, scripted navigation, nested frames, audio and dynamic code evaluation. Only use trusted artwork.

A file can play without any custom functions. For accurate pause and power control, implement the methods below. The player sends a target of 30 frames per second. It also schedules animation frames and pauses existing CSS animations. Use the pause signal to stop your own timers.

```js
let paused = false, limit = 30, interactive = true;
window.wallpaperEffect = {
  setPaused(value) { paused = value },
  setFrameRate(value) { limit = value },
  setInteractionEnabled(value) { interactive = value }
};
```

Use pointer events for touch and preview clicks. Desktop surfaces leave input with desktop icons. Test offline, resize the window, then test on each device. A page that works in an ordinary browser may rely on features the wallpaper player blocks.

## Troubleshooting

| Symptom | What to change |
| --- | --- |
| Missing images or blank preview | Embed the actual image bytes and remove external dependencies. Check JavaScript errors in a browser. |
| The file is too large | Resize the background, compress it as JPEG or WebP, then embed it again. |
| Motion moves off the object when rotated | Apply the same crop and scale to the artwork and its effect mask. |
| The device gets hot | Lower the canvas resolution and particle count. Pause when hidden. |
