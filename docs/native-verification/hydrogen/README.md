# Hydrogen 返修独立复验

**放行。** 上轮阻塞的 Month 和 Year 在两个 Release 上均已可读。390×844 用键盘选中 Month 后，焦点环、完整文字和月份读数同时可见。本次定向路径未发现新缺陷。

## 实际运行条件

2026-12-11 21:23–21:30（UTC+8），mac-mini。应用源码为 `787ba68bca2bfa553a0d18ea740af92da07c2673`。复用现成产物，实际读取下列文件计算 SHA-256，与[候选证据头 §13](https://github.com/mylxsw/flutter-frosted-glass/blob/8f3a360b439ae82795622d433068d1557a2fa71f/docs/quality-pass-report.md) 一致。

| 端 | 实际入口 | SHA-256 |
|---|---|---|
| Web | T3 浏览器打开指定的 [Web Release](http://mac-mini.tailaaa6be.ts.net:18090/tabs-contrast/)，对该路径的 main.dart.js 取哈希 | `e65f87428560618999916700c092ae3ff6a0d1aaeae167fd7e15b42cd68d06ff` |
| macOS | 从 /tmp/frosted-render-ab/tab-contrast-final.app 启动前台窗口，对 App.framework/Versions/A/App 取哈希，运行日志确认 Impeller MetalSDF | `13533f6b66f8efe5edfdb29475ddb943abe345829fda3c39a9d86b7b3118989c` |

Web 通过浏览器点击、按键并向实际渲染视图发送指针按下、连续移动和释放。原生端复用输入辅助函数，用 macOS 事件驱动前台窗口，按该进程的窗口 ID 截图。以下新帧均来自本轮。[拍摄时间与帧索引](frames.tsv)

## 上轮阻塞项的同点复测

打开 GlassSegmentedTabs → Preview，选择 Light 和 Mosaic，保持默认 Week；四张原图都有 52.1 km 周读数。在原始 PNG 中从左上角计数，使用 §13 的同一对文字和相邻底色像素，按 sRGB 相对亮度计算局部对比度。旧值取自上轮记录，未重新运行旧包。

| 端与尺寸 | 标签 | 文字坐标 / 背景坐标 | 本轮文字 RGB / 背景 RGB | 旧值 → 本轮 | 原始 PNG |
|---|---|---|---|---:|---|
| Web 1180×905 | Month | (723,507) / (725,507) | (11,11,12) / (149,152,154) | 1.60 → **6.78∶1** | [宽](web-wide.png) |
| Web 390×844 | Year | (302,487) / (302,491) | (11,11,12) / (178,182,184) | 1.87 → **9.63∶1** | [窄](web-narrow.png) |
| macOS 1180×905 | Month | (758,536) / (759,536) | (11,11,12) / (169,174,175) | 1.85 → **8.77∶1** | [宽](mac-after-Light-Mosaic-1180.png) |
| macOS 390×844 | Year | (300,539) / (298,539) | (11,11,12) / (178,183,185) | 1.85 → **9.71∶1** | [窄](mac-after-Light-Mosaic-390.png) |

## 材质、边缘与焦点

- 两端在 390×844 的 Light + Mosaic Preview 拖到 Year，按左键得到 Month（214 km），按右键又回到 Year（2480 km）。Month 的末尾 h 完整，蓝色焦点环落在选项轮廓内。[Web 聚焦原图](web-focus-month.png) · [macOS 聚焦原图](mac-preview-390-left.png) · [连续操作](preview-input.jpg)
- 两端宽窄窗口均检查 Light、Dark 下的 Mosaic、Aurora。Mosaic 在轨道内仍能区分深砖与浅缝。Web 宽窗轨道内两点为 (176,180,182) 和 (230,232,234)，外侧为 (54,68,66) 和 (240,244,243)；macOS 窄窗内为 (175,179,180) 和 (233,234,235)，外侧为 (54,69,66) 和 (240,244,243)。坐标同 §13 的无文字取样，四个外侧点逐点等于旧值。Web 另对同一窗口区域 x=30…359、y=681…819 连拍，Dark Mosaic 两帧相同，Light 与 Dark Aurora 两帧都有变化。[宽窗](wide.jpg) · [窄窗](narrow.jpg) · [连续背景帧](motion.jpg)
- 两端的 Dark Mosaic 和 Dark Aurora 图标 States 均从 Motion 拖到 Code，左键回 Motion，右键再到 Code。检查了三个图标、标签末尾和焦点环的左右边缘。[Web](web-states.jpg) · [macOS](mac-states.jpg)

## 引擎日志涉及的输入路径

| 390×844 实操 | 双端结果 |
|---|---|
| Button Group 横向与纵向 | 从 Stack 按下，越过组边缘再释放，原选中的 Align 保持；普通点击或键盘激活能改变选中项。Web 从 Align 用右键或下键再按空格选中 Stack；macOS 横向从 Stack 用右键和空格选中 Share，纵向从 Align 用下键和空格选中 Stack。[动作帧](group.jpg) |
| Slide to Confirm | Preview 短拖释放回 Ready；长拖完成后出现 Released / Unplugged，Reset 后回到 Ready。States 中 Tab 聚焦底部可操作的 High Contrast，Enter 后该行变为 Confirmed ✓。上方固定示例单独辨认。[动作帧](slide.jpg) |

本轮原生进程的 stderr 中，XR→BGRA8 格式校验错误为 **0 条**。实操中未见黑帧、输入失效或控件未复位。首次按钮组试走时焦点仍在导航按钮，空格打开目录；重新启动同一 Release，先确认组件焦点环，再重做键盘操作。首次试走不计为功能通过依据。[Tabs 日志](native.log.txt) · [横向日志](horizontal.log.txt) · [纵向与滑动确认日志](vertical.log.txt)

本结论限于此次返修及指定的关联回归。未重验其余组件、其他平台、文字缩放、其他显示器或长时间运行；历史引擎警告在其他条件下的发生率仍未知。
