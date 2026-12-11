# mac-mini 原生 Release 独立验收

**结论：暂缓放行。** Light + Mosaic 下，Segmented Tabs 的未选中文字会压在深色方块上。宽窗和 390×844 都能复现。重点输入路径中，侧面板长拖关闭并用空格重开、弹窗 Esc 关闭并回焦、图标标签拖动和左方向键、滑动确认及按钮组拖出取消，均已在候选窗口独立操作。

## 候选与实操条件

| 项目 | 本次记录 |
|---|---|
| 候选证据 | [4b816140，质量报告第 11–12 节](https://github.com/mylxsw/flutter-frosted-glass/blob/4b816140cb16bace7a44a969bef07a13c2d77496/docs/quality-pass-report.md) |
| 应用源码 | [ba9b735](https://github.com/mylxsw/flutter-frosted-glass/commit/ba9b735c2b4890b409423b75e7dae5a50fca535e)，归属取自候选报告 |
| 运行包 | mac-mini 的 `/tmp/frosted-render-ab/narrow-tabs-release.app`，版本 0.1.0 (1)，启动日志为 Impeller Metal |
| 实测产物指纹 | App.framework/Versions/A/App 的 SHA-256 为 `44092b6d27e5d97bc72bd3403bfae547a8fef0f9f8ccc16c180866bb8cbcdfd6`，与第 11 节一致 |
| 环境与输入 | 2026-12-11，UTC+8，macOS 26.6.2 (25G83)。本机已有发送输入和录屏权限。在本次启动的独立进程上以 AX 定位窗口和控件，以 CGEvent 实际点击、滚轮、按键和拖动。截图按该进程的窗口 ID 获取。重点路径复用了本机已有的输入辅助函数和部分动作序列，独立重跑，并以本次帧和读数核对结果 |
| 实测尺寸 | 主矩阵窗口 1180×905 pt，窄窗 390×844 pt，均含原生标题栏。定向检查另用 1180×760 和 1280×800。以截图尺寸和对应动作记录为准 |
| 对照依据 | [原独立基线的 16 项矩阵](https://github.com/mylxsw/flutter-frosted-glass/blob/28954d4ac033a598484f0ffa9fe60762c185befe/docs/component-quality-audit.md)、[原作组件文档](https://liquidglass.onemorethink.dev/docs)、[原作源码](https://github.com/bilalgursen/liquid-glass/tree/b46fc979769eee55bac92deb2c3c738d40aa14c9)。Surface 参照 Card 的材质，Sheet 参照 Dialog 的浮层。Flutter 端检查背景取样、裁切和前景辨识度。原作 WebGL2 的光学折射不作为逐像素标准 |

## 放行阻塞项：未选中的时间范围在静态纹理上难以辨认

1. 打开 GlassSegmentedTabs → Preview，保持默认 Week 选中。
2. 切为 Light，在 Inspector 选择 Mosaic，关闭 Inspector。
3. 宽窗看 Month；缩到 390×844，看 Year。文字落在深色方块上的部分很难分辨，同一行的白底 Week 清晰。
4. 在未压缩的宽窗 PNG 中取左上为原点，文字像素 (758,536) 为 RGB (102,102,110)，相邻背景 (759,536) 为 (52,66,63)。窄窗 (300,539) 与 (298,539) 得到相同的一对值。按 sRGB 相对亮度计算，两处均约 **1.85∶1**。该值只描述这两个采样位置。

[宽窗原始 PNG](frames/Mosaic-SegmentedTabs-Preview.png) · [390×844 原始 PNG](frames/narrow-SegmentedTabs-Preview.png)

## 重点操作及结果

| 入口 | 输入与结果 | 本次窗口截图 |
|---|---|---|
| Sheet → Preview | 先点搜索栏并输入 glasssheet，使原焦点在输入框。鼠标打开 Open Side Sheet；从面板左侧抓手水平拖动 205 pt 并释放，面板消失。直接按一次空格，Side Inspector Sheet 再次出现 | [过滤、打开、拖关、重开](frames/sheet-input.jpg) |
| Dialog → Preview | 先将焦点放在搜索栏，鼠标点 Launch Modal Dialog。Esc 后弹窗消失，随即按一次空格，同一弹窗重新出现。回焦由重新激活触发按钮验证 | [打开、Esc、空格](frames/dialog-input.jpg) |
| Segmented Tabs → States | 390×844，Dark + Mosaic 与 Dark + Aurora 各自重做。Frost、Motion、Code 与三个图标完整。从 Motion 向右拖 96 pt 选中 Code，左方向键返回 Motion。静止时蓝色焦点环在轨道内 | [两种背景的连续动作](frames/tabs-input.jpg) |
| Slide to Confirm | 在窄窗 States 底部的 High Contrast 活动示例长拖约 198 pt，标签变为 Confirmed ✓。另一次从键盘 Tab 到同一轨道，Enter 也能确认。Preview 中切换 Trailing Fill + Async，Tab 聚焦后 Enter，出现 Unlocking，随后进入 Unplugged，再用 Reset 恢复 | [起始、聚焦、确认、复位](frames/slide-input.jpg) |
| Button Group → Preview | 390×844，横向和纵向各做一次。Align 已选中，在 Stack 按下后继续拖到组外释放，Align 保持选中。移开指针后，拖动前和释放后整窗的解码 RGB 完全相同。普通点击 Stack 后，选中外观随之变化 | [两种方向的拖出与普通点击](frames/group-input.jpg) |

补测 Bare 模式时，短拖释放后仍为 Ready，长拖完成后变为 Released / Unplugged；将宽窗缩为 390×844，确认状态保留。Reset 后用 Tab 聚焦，右方向键、Home、End 均发送到轨道，End 完成确认。Sheet 的行内抓手下拖 158 pt 后面板消失，并出现 Restore Inline Sheet。深色 Slider 从 68 拖到 34，按住时出现 34% 气泡，放开后仍为 34。Select 用下方向键和 Enter 提交 Web CanvasKit，随即用空格再次展开。ActionButton 显示 Publishing… 后进入 Published。[拖动与键盘帧](frames/gestures.jpg) · [附加操作](frames/additional.jpg) · [Inspector](frames/inspector.jpg)

## 16 项组件与证据索引

宽窗按 Neutral、Mosaic、Aurora 分别检查亮暗外观，窄窗另附详情。每张拼图上方标明来源帧。Neutral、Mosaic、Aurora 分别对应亮、亮、暗；extra-Neutral、extra-Mosaic、extra-Aurora 分别对应暗、暗、亮。窄窗 narrow 前缀是亮色 Mosaic；last-Neutral 和 last-Aurora 分别是亮色 Neutral 和暗色 Aurora。宽窗和窄窗详情可放大查看。[各帧拍摄时间和来源指纹](frames.tsv)

| 组件 | 原生窗口观察 | Preview / States | 窄窗 |
|---|---|---|---|
| Surface | 彩色条穿过玻璃时边缘软化；标题和外侧纹理仍有清楚的边界。States 能区分各层级与零模糊对照 | [宽](frames/Surface.jpg) | [窄](frames/Surface-narrow.jpg) |
| Card | Preview 卡内色块比外侧纹理柔和；States 的选中边框、禁用行可区分 | [宽](frames/Card.jpg) | [窄](frames/Card-narrow.jpg) |
| Button | Play 及语义按钮在纹理上保留轮廓，States 展示普通、着色、弱化和禁用外观 | [宽](frames/Button.jpg) | [窄](frames/Button-narrow.jpg) |
| ActionButton | 主体与右侧小圆钮清晰分开；忙碌、成功和重试有不同的前景 | [宽](frames/ActionButton.jpg) | [窄](frames/ActionButton-narrow.jpg) |
| ButtonGroup | 连续轨道内有独立的选中底色；横竖两组拖出均取消 | [宽](frames/ButtonGroup.jpg) | [窄](frames/ButtonGroup-narrow.jpg) |
| SlideToConfirm | 确认后绿色勾与轨道文案一起变化，固定 Confirmed 示例与底部可操作示例分别核对 | [宽](frames/SlideToConfirm.jpg) | [窄](frames/SlideToConfirm-narrow.jpg) |
| SegmentedTabs | 三个带图标的 States 标签可读、可拖动。Preview 四段时间范围在亮色 Mosaic 有上述对比度问题 | [宽](frames/SegmentedTabs.jpg) | [窄](frames/SegmentedTabs-narrow.jpg) |
| Switch | 开关位置和填色共同表达状态。禁用行较弱；Dark 的白色滑块和轨道可区分 | [宽](frames/Switch.jpg) | [窄](frames/Switch-narrow.jpg) |
| Checkbox | 勾选、部分选中与禁用示例可区分；深色禁用底没有整块发白 | [宽](frames/Checkbox.jpg) | [窄](frames/Checkbox-narrow.jpg) |
| Select | 查看闭合和展开的菜单；States 中占位、已选、校验错误、禁用分别显示 | [宽](frames/Select.jpg) | [窄](frames/Select-narrow.jpg) |
| TextField | 输入框、清空按钮和错误提示分层可辨；禁用框在暗色背景下保持弱化 | [宽](frames/TextField.jpg) | [窄](frames/TextField-narrow.jpg) |
| Slider | 连续和分段轨道均有亮色滑块，禁用滑块更暗，活动区段有蓝色填充 | [宽](frames/Slider.jpg) | [窄](frames/Slider-narrow.jpg) |
| Badge | Preview 的 New 徽标贴着卡片上缘；States 中五类徽标保留各自文字和色调 | [宽](frames/Badge.jpg) | [窄](frames/Badge-narrow.jpg) |
| Dialog | 行内样例和真正的模态窗分别核对；弹窗打开后背景压暗，面板和按钮仍可辨 | [宽](frames/Dialog.jpg) | [窄](frames/Dialog-narrow.jpg) |
| Sheet | 行内底部面板、底部弹层、侧面弹层分别观察；长拖和键盘重开见上表 | [宽](frames/Sheet.jpg) | [窄](frames/Sheet-narrow.jpg) |
| Toast | 行内示例、状态色提示和右下角的通知叠层分别观察；宽窗通知未遮住顶部导航 | [宽](frames/Toast.jpg) | [窄](frames/Toast-narrow.jpg) |

[窄窗目录与导航](frames/directory-narrow.jpg) · [Neutral 目录](frames/Neutral-directory.jpg) · [Mosaic 目录](frames/Mosaic-directory.jpg) · [Aurora 目录](frames/Aurora-directory.jpg) · [实际展开的浮层](frames/layers.jpg)

## 材质和运行日志

在 1280×800 深色 Surface 窗口中，对比窗口坐标 x=400…999、y=650…719 的 42,000 个背景像素。Mosaic 相隔 1.11 秒，两帧像素完全相同；Aurora 相隔 1.08 秒，同一区域的每个像素均有变化。[Mosaic 原帧一](frames/material-Mosaic-1.png) · [原帧二](frames/material-Mosaic-2.png) · [Aurora 原帧一](frames/material-Aurora-1.png) · [原帧二](frames/material-Aurora-2.png)

Mosaic 用饱和色块提供固定边缘，适合比较玻璃内外纹理，也暴露了未选中文字的局部对比度问题。Aurora 的移动光带适合看透明度与叠层。Surface 自身的演示色条也会动，所以判断背景是否静止时需避开演示色条。Dialog 与 Sheet 打开后背景压暗，面板边缘仍可辨。Toast 的三条通知折叠时显示计数与展开按钮。[材质双帧](frames/material.jpg) · [浮层](frames/layers.jpg)

窄窗纵向按钮组及滑动确认的连续操作中，候选进程输出 Impeller 的 XR→BGRA8 像素格式校验错误。此轮仍能完成输入和截图。日志没有给出具体控件名，单凭该行无法将错误归到某个组件，也无法据此判定窗口发生了黑屏。[本次进程日志摘录](native-log.txt)

## 验收边界

本轮使用 mac-mini 桌面、本地鼠标和键盘输入、普通文字缩放。未覆盖触摸屏手势、VoiceOver 朗读顺序、自定义文字缩放、其他显示器色域和其他平台。材质判断来自实际帧及局部取样，动画没有测量逐帧耗时。报告中的参考来自原作与基线文档，没有重新录制原作网站。候选报告或修复方的截图均未计入本轮操作结果。
