# Liquid Glass 双组件样板

[内网试玩](http://mac-mini.tailaaa6be.ts.net:18090/liquid-pilot/) · [同背景旧版](http://mac-mini.tailaaa6be.ts.net:18090/baseline/) · [桌面录屏](screenshots/liquid-pilot/web.mp4) · [390×844 确认与重置录屏](screenshots/liquid-pilot/narrow-confirm-reset.mp4)

首次进入时折射开启。点击 Refraction 可在相同纹理上切换光线位移。Button 会计数，Slide 短拖回弹，拖到底显示 Stopped，Reset slide 返回起点。键盘将焦点移到 Slide 后可按 End 确认。Reduce motion 可在相同场景里检查减弱运动模式。

## 同一背景、同一状态

![Button 静置，原作、旧版和样板](screenshots/liquid-pilot/compare-button.png)

![Slide 拖动中，原作、旧版和样板](screenshots/liquid-pilot/compare-slide.png)

三列均取自 Chrome 1280×800。原作列使用原作文档页的运行组件，在本地浏览器里将父容器铺上从样板场景导出的 900×680 纹理，并对齐控件中心。中列使用从 2d871cd 导出的组件库，同一演示布局用 RawImage 显示纹理。右列使用本分支。Slide 均从左端拖动 88 个逻辑像素后按住。原作示例关闭蓝色填充，图标、文案与尺寸沿用各自示例。原站初始画面可看 [Button](screenshots/liquid-pilot/reference-button.png) 和 [Slide](screenshots/liquid-pilot/reference-slide.png)。

光学实现参考 [engine.ts 固定版本](https://github.com/bilalgursen/liquid-glass/blob/03e26e0836357ade7931f55cb4a11cfe9c92076c/src/components/liquid-glass/engine.ts#L1459-L1475)，原作许可见 [MIT](licenses/liquid-glass-MIT.txt)。

## 折射测量

样板生成一次背景纹理，背景图与两个镜片共享这份像素。绘制时把镜片的局部坐标换算成背景坐标，因此拖动、按压、缩放时仍采样当前位置。着色器轻微放大中央区域，沿曲面法线增加边缘位移，再从近邻颜色计算有方向的边光。按钮文字和滑块箭头绘制在镜片上方。

- Button 的 [开](screenshots/liquid-pilot/web-on.png) / [关](screenshots/liquid-pilot/web-off.png) 原图均为 1280×800。在 y=317 的同一条亮线上，红通道峰值从 x=660 移到 657。在 y=357，另一侧从 x=646 移到 650，分别为 3 和 4 像素。
- 在上述两图中，排除顶部 40 行、Button 区域 x=580…699/y=305…369 和 Slide 区域 x=430…849/y=410…539 后，910,400 个背景像素逐通道完全相同。在按钮文字区域 x=609…671/y=328…345，关闭图中最暗的 148 个字形像素（RGB 均低于 52）最大通道差为 1/255。
- 拖动中的 Slide 可看 [镜片放大图](screenshots/liquid-pilot/slide-optics.png) 或 [开](screenshots/liquid-pilot/slide-on.png) / [关](screenshots/liquid-pilot/slide-off.png) 原图。在两张 2× 截图的 x=1140…1183/y=917…961 内，箭头的 312 个纯白像素全部保持纯白。

## 交互与验证

![390 像素宽的关轨、确认和重置](screenshots/liquid-pilot/compare-transition.png)

旧版填充层会在成功转场中继续绘制一份反色提示。现在它和普通提示使用同一个可见条件，填充和轨道可继续收缩。Chrome 390×844 实跑中，长拖显示 Stopped，重置后辅助功能读数回到 0%。新增回归测试专门检查过渡中的绘制命令，在 2d871cd 上能复现失败。

| 平台 | 运行证据 |
| --- | --- |
| Chrome / CanvasKit | [悬停、按压、短拖、长拖与重置](screenshots/liquid-pilot/web.mp4)，[窄屏减弱运动下按 End 确认](screenshots/liquid-pilot/web-narrow-key.png)，[窄屏确认转场](screenshots/liquid-pilot/narrow-confirm-reset.mp4) |
| macOS / Impeller Metal | [悬停](screenshots/liquid-pilot/mac-hover.jpg)、[按住](screenshots/liquid-pilot/mac-press.jpg)、[短拖](screenshots/liquid-pilot/mac-short-held.jpg)、[回弹](screenshots/liquid-pilot/mac-rebound.jpg)、[成功](screenshots/liquid-pilot/mac-confirmed.jpg)、[重置](screenshots/liquid-pilot/mac-reset.jpg)、[窄窗口减弱运动与键盘确认](screenshots/liquid-pilot/mac-narrow-key.jpg) |

两端均在 Mac mini 上使用 Flutter 3.47.2。Web 使用 FragmentProgram 绘制共享纹理，未使用 ImageFilter.shader。镜片采样范围限于应用显式提供的背景图，任意叠加的 Flutter 控件和系统窗口不属于输入纹理。iOS、Android、Safari 与其他 Web 渲染器尚未实测。

## 复现

从仓库根目录执行定向测试：

```sh
flutter test --name 'GlassSlideToConfirm|GlassButton' --reporter expanded
```

分别在 example 目录启动 Chrome 或原生 macOS：

```sh
cd example
flutter run -d chrome -t lib/liquid_pilot.dart
```

```sh
cd example
flutter run -d macos -t lib/liquid_pilot.dart
```

现有 Tailscale 端口 18090 转发到 Mac mini 的 127.0.0.1:8092。该内网入口使用以下发布构建：

```sh
cd example
flutter build web --release --no-web-resources-cdn --no-wasm-dry-run \
  --base-href /liquid-pilot/ -t lib/liquid_pilot.dart
```

样板使用独立示例入口。与 2d871cd 对比，既有组件实现仅 glass_button.dart 和 glass_slide_to_confirm.dart 发生变化。其余 14 件的源文件、GlassSurface、主题和常规 gallery 入口均保持原版本。可用以下命令复查：

```sh
git diff --name-status 2d871cd HEAD -- lib/src example/lib/main.dart example/lib/src
```
