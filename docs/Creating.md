# 用一份 HTML 文件制作壁纸 · Creating a wallpaper

把[中文提示词](../shared/prompt-zh.txt)或[英文提示词](../shared/prompt-en.txt)和原图交给自己的 AI 工具。要求交付一个可以直接打开的文件。参考[完整示例《月潮》](../shared/wallpaper.html)。

## 文件要求

- 单个 UTF-8 网页，后缀为 `.html` 或 `.htm`，上限为 16 MiB。宽屏和竖屏都要测试。
- 图片、字体使用内嵌数据，例如 `data:image/webp;base64,…`。样式和脚本直接写在文件里。引用本地路径、外部脚本库、网络接口或另一个网页都不能正常工作。
- 动画可以使用 Canvas、CSS 或 WebGL。保持主要景物不变，只在水面、灯光、云雾等局部区域绘制动画。手机屏幕较窄时，裁切要以主体为中心，避免直接拉伸。
- 用 `requestAnimationFrame` 安排绘制。一次只申请下一帧，按时间更新动作。页面恢复后限制第一帧的时间差，避免动作突然跳动。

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
