# Compact Sheet 独立复验

**放行候选 `f8d85c3`。** 390×844 下，macOS 和 Web 的侧边、底部 Sheet 均能短拖回弹、长拖关闭。长拖关闭后按一次空格能重开。Esc 关闭后再按一次空格，也能重开同一个面板。内联面板长拖后可以恢复。本轮未发现需要返修的问题。

## 运行身份

2026-12-11（UTC+8），在 mac-mini 复用现成 Release。Web 使用指定预览地址，以浏览器点击、按键与发送到页面的连续指针事件操作；macOS 使用前台应用窗口、系统鼠标和键盘事件，按窗口 ID 截图。辅助函数复用本机已有输入工具，所有结果和图证均为本轮采集。[候选报告 §14](https://github.com/mylxsw/flutter-frosted-glass/blob/b5fb775ae39bbf7fec868257a85bfade102af34f/docs/quality-pass-report.md) · [截图索引和时间](frames.tsv)

| 实际运行入口 | 指纹 SHA-256，与 §14 一致 |
|---|---|
| [Web Release](http://mac-mini.tailaaa6be.ts.net:18090/sheet-compact/) 的 main.dart.js | `5c5d7f17d8b47d557ab8db2349cbf5dc49761de2ef8c0a9fdb44c2bea56e06b9` |
| /tmp/frosted-render-ab/sheet-compact-release.app 的 App.framework/Versions/A/App，Metal Impeller | `f31cb287eb4e19171aa1ad805b96a7f8bfb22bf31968dd6910ec175d213d8e7a` |

## 双端拖动和焦点

在 Light + Neutral 打开 GlassSheet → Preview。原生尺寸为含标题栏的 390×844 pt，浏览器视口为 390×844 CSS px。下表边缘位置从对应 PNG 左上角起算。侧边在 y=575 沿水平方向取左边缘，底部在 x=195 沿竖直方向取上边缘。三个数字依次对应打开、按住短拖、松手回弹。

| 入口与动作 | macOS 边缘位置 | Web 边缘位置 | 长拖与后续操作 |
|---|---|---|---|
| Open Side Sheet，向右短拖 28 | x = 30 → 58 → 30 | x = 30 → 57 → 30 | 向右拖 200 关闭；Space 重开 → Esc 关闭 → Space 再开。两次重开之间没有点击或 Tab。[macOS 七帧](mac-side.jpg) · [Web 七帧](web-side.jpg) |
| Open Bottom Sheet，向下短拖 22 | y = 648 → 670 → 648 | y = 648 → 669 → 648 | 向下拖 120 关闭；同样用 Space、Esc、Space 验证两次回焦。[macOS 七帧](mac-bottom.jpg) · [Web 七帧](web-bottom.jpg) |
| Inline Bottom Sheet，向下拖 106 | 面板消失，出现恢复按钮 | 同左 | 点击 Restore Inline Sheet，两端均恢复行内内容。[双端前后帧](inline.jpg) |

## 材质与边缘

两端分别在浅色 Mosaic、深色 Aurora 打开侧边和底部 Sheet。面板内的色块边缘变软，面板外仍能看到压暗后的背景轮廓。标题、抓手和按钮保留清晰边缘，圆角外没有观察到模糊外溢。[双端浮层](material.jpg) · [未压缩原图](raw)

每种条件在打开的同一面板上连续抓两帧，以解码 RGB 的像素差复核背景取样。侧边窗内取 x=120…299、y=445…579，底部窗内取 x=52…299、y=758…772。浅色 Mosaic 的四组区域均为 0% 像素变化。深色 Aurora 的侧边区域在 Web、macOS 分别有 72.3%、72.9% 变化，底部区域分别有 33.3%、34.6% 变化。这些比例描述两帧间的变化，不代表模糊强度。

## 52 / 64 px 和 pointer cancel

在 mac-mini 将候选完整 SHA `f8d85c3e6376730a0dce5a3bb98e4e74e237678d` 导出至独立临时目录，离线解析依赖后用 §14 的过滤条件运行测试。**7/7 通过**。[本轮完整测试输出](tests-log.txt)

- 三个紧凑尺寸分别是最大高度 64 的底部面板、最大宽度 64 的侧面板、父容器限高 52 的底部面板。用例先断言实际渲染尺寸。按实际尺寸的 25% 拖放会回弹；拉到 40% 后发送 pointer cancel 会回弹、关闭次数为零；拉到 40% 后正常松手，关闭次数为一。35% 对应 64 px 时的 22.4 px 和 52 px 时的 18.2 px。用例从两侧检验门槛，未断言恰好相等时的行为。
- 第四项从底部标题拖动再取消，面板回到原位置；另三项覆盖桌面底部面板最大宽度与 Esc、按实际高度拖关并回焦、鼠标打开侧面板后的键盘焦点恢复。
- 现成 Gallery 没有设置 52/64 px 的入口。上述尺寸和取消事件由 Widget 测试构造；双端 Release 使用的是界面真实提供的尺寸。

## macOS 原生窄屏补验

| 入口 | 实际结果 |
|---|---|
| Badge → Inspector | 选择 Success、LG 并开启 Status Dot。关闭 Inspector 后出现较大的绿色 New 徽标，带状态点。另一次开启 Pulse Dot，连续帧中的点发生变化；第 1、4 帧的像素差限于点周围的 17×16 区域。[配置与输出](badge.jpg) |
| Switch / Checkbox → States | Off 点击后变为 On，禁用 Off 点击后保持原样。连续点击 Mixed 三次，横线 → 空框 → 勾 → 横线；点击禁用 Checkbox 前后整窗 RGB 相同。[状态帧](states.jpg) |
| Slider → States | Tab 到 Discrete，初值 60，右键到 80，左键回 60。拖动 Continuous 后滑块移动；在禁用轨道拖动，禁用滑块位置保持不变。[状态帧](states.jpg) |
| Action Button → Preview | Forced State 保持 Live，关闭 Simulated Success。点 Publish 后出现 Publishing，再进入 Failed · Retry；点击 Retry 后再次进入 Publishing，随后再次失败，与配置一致。[两次完整操作](action.jpg) |

本轮未测真实触摸设备、不同文字缩放、Pulse 的精确周期、600 px/s 快甩的临界速度，亦未重跑所有组件或完整测试套件。上述五个额外组件的独立补验仅在 macOS 执行。
