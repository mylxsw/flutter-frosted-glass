# Button 与 Slide to Confirm 视觉候选

[亮色全景](screenshots/liquid-astra/light.png) · [暗色全景](screenshots/liquid-astra/dark.png) · [桌面录屏](screenshots/liquid-astra/desktop.mp4) · [窄屏录屏](screenshots/liquid-astra/narrow.mp4)

先看按钮按下时两侧的弧线，再把滑块拖到文字中间停住。半途松手可以看回弹，滑到底可以看确认和复位。当前只改这两个组件和它们使用的镜片、样板与验证工具，公开构造参数不变。其余 14 个组件未改。

## 离线试玩

本次交付的文件是 `LiquidPilot-382f33d.zip`，保存在隔离工作树的 `build/handoff/`。完整解压后双击 `LiquidPilot/Start.command`，或进入该目录执行 `python3 launch.py`。需要 Python 3.8 以上和现代浏览器。启动器只监听本机 `127.0.0.1` 的随机端口。按 Ctrl+C 退出。无需 Flutter、Tailscale 或外网。

底部从左至右可切换明暗、测试网格、折射、减弱动效和重置滑块。Play 点击后计数加一。Snooze 在样板里也能重置滑块，不会创建闹钟。

- 代码与构建版本 `382f33de9f352812433c49e9a806d54cc50254e7`
- 上次样板 `42d1fc58afdc17fe77c9a905b0a182dafe99ebe6`，基线 `2d871cd5038020ff5bb5dc4e9556db3d6bf4cd7f`
- ZIP 共 14,016,019 字节，SHA-256 为 `774cde615486ab00455bd7f2db607552179a44303d03ba0c4a85705b894e4bc4`
- 分支 `t3/liquid-glass-pilot-astra63`。交付时 GitHub 将指定仓库标记为公开。分支保留在本机，附带基于上次样板的增量 Git bundle。没有向公开仓库推送、开 PR、合并或操作 CI。

## 原作、上次样板与本次候选

三列从左到右分别是原作文档运行页、上次样板的组件和本次候选。统一用 1280 × 800 的浏览器窗口，设备像素比为 2。每行从三张实拍中以相同范围裁取，未对组件截图单独缩放、调色或描边。回弹行展示松手后的落点，过程见录屏。三次运行各自计时，扫光位置和动画帧并不严格同步。

### Button

![Button 亮色、暗色、悬停、按下、拉动、释放和测试网格](screenshots/liquid-astra/button.png)

原来的强纹理很容易让人注意到背景位移。换回原作的 13 × 7 渐隐细网格、40 像素间距和约 133.43 × 64 的 Play 后，旧版亮色几乎看不到折回的横线，暗色上沿有一整条厚亮边。悬停、按压和拉动时反光的变化也很小。

本版按曲面高度计算光照，静止时将大部分弯折集中在边缘约 9.4 个逻辑像素内。透明款中央保留原网格间距。顶部阴影、两侧亮弧、下方投影分别处理。悬停时镜片长大，按下时触点周围变亮，向外拉会沿手势方向伸展，松手后弹回。拉出范围取消点击，保留键盘操作。对照原作，按下时左右回折线仍偏长，拉动时的上下伸展稍小。

[按下](screenshots/liquid-astra/pressed.png) · [向外拉](screenshots/liquid-astra/pulled.png) · [网格开折射](screenshots/liquid-astra/grid-on.png) · [网格关折射](screenshots/liquid-astra/grid-off.png)

### Slide to Confirm

![滑块亮暗静置和半拖、松手、成功、重置](screenshots/liquid-astra/slide.png)

参照闹钟示例，轨道可见尺寸为 288 × 96，瓷白圆钮直径 88，方形图标为 28。橙色 Snooze 在上方，轨道不带蓝色进度填充。旧版半拖时，白底遮住了下面的字，轨道整体带橙色，方块随镜片一起变大。

本版拖动时把圆钮下方的一小块轨道、文字和可选填充画成第二张纹理。圆钮从白色变透明，中心最多放大约 12%，边缘把下方的笔画折回，方块独立保持大小。暖光集中在朝向 Snooze 的上弧。未到 85% 松手会弹回，过线确认后收起轨道，显示 Stopped 和勾号，样板在 2.6 秒后重置。原作半拖时暗色上沿的暖光仍更亮，右侧字形的彩色折边也更明显。

[半拖](screenshots/liquid-astra/half.png) · [确认](screenshots/liquid-astra/confirmed.png) · [复位](screenshots/liquid-astra/reset.png)

为分离场景差异，中列使用从 `42d1fc5` 导出的库和着色器，换用同一演示外壳、文字、图标与组件配置。旧版 XL 轨道高 92，外层仅沿纵向放大到 96，并补偿外边距。旧版 Snooze 因桌面按钮密度略矮。手势以约一半行程为准，触发拖动的最小距离会影响旧版落点。新版仅在使用液态背景的 XL 路径采用 96 高度，普通路径仍为 92。

## 网格复核

Button 对照图最后一行把网格线加粗至 2 个逻辑像素，间距仍为 40。原作仅在当前浏览器内调整网格线样式。线条穿过透明中心后，在曲面上下缘各多出现一道折回线。下表统计两条边上分别能找到这道线的采样列数。

| 场景 | 上缘 | 下缘 | 两道折回线相对中心的纵向位置 |
| --- | ---: | ---: | --- |
| 原作 | 134/134 | 134/134 | −26.75、+26.75 |
| 上次样板 | 0/134 | 0/134 | 该范围未检出 |
| 本次候选 | 134/134 | 134/134 | −27.25、+26.75 |
| 本次关闭折射 | 0/134 | 0/134 | 中部两条原线仍在 |

复核时取镜片中央宽 80、高 64 个逻辑像素的区域。以物理像素计，横坐标相对中心取 −80 到 79，去掉距两条竖线中心 ±40 不超过 6 的列，剩余 134 列。由上向下从 0 开始计数，在第 2–16 行及第 113–125 行中逐列找红通道小于 145 的深色线条。取覆盖列数最多的第一行，按像素中心换算位置。阈值改为 120 和 165 时覆盖列数不变。这个检查只描述网格回折位置，材质、阴影和动作还需结合上方全图和录屏判断。

## 实跑与边界

- MacBook Pro，Flutter 3.47.6，Dart 3.13.5。通过后台 Chromium 152 的正常入口运行 Flutter Web release / CanvasKit。桌面 1280 × 800，窄屏 390 × 844。[窄屏静置](screenshots/liquid-astra/narrow.png) · [减弱动效下 Tab 聚焦、End 确认](screenshots/liquid-astra/narrow-key.png) · [重置](screenshots/liquid-astra/narrow-reset.png)
- 浏览器实际执行悬停、点击和键盘输入。为稳定记录按住、拖动和释放，向 Flutter 视图派发标准指针事件，未写入组件状态。录屏里的系统指针可能停在起点。录屏与最终包的应用主程序、着色器和字体相同，重新打包只改了字体许可文件尾空格和 Flutter 生成的缓存版本号。最终 ZIP 另行解压启动，实测 [点击后半拖](screenshots/liquid-astra/zip-held.png)、[拉到底](screenshots/liquid-astra/zip-stopped.png) 和 [自动复位](screenshots/liquid-astra/click.png)。
- 定向静态检查通过。Chrome 定向测试 8 项通过，覆盖拖动取消、键盘、短拖、重复确认保护、失败恢复、过渡文字、减弱动效、高对比度、窄屏重置与轨道模糊。
- 暖色来自样板提供的相邻控件颜色和方向。镜片只读取显式传入的背景和滑块局部图层。局部图层在拖动时有额外绘制开销，低端设备帧率未测。
- 为避免抢占前台，未启动原生 macOS 窗口。没有实测 Safari、手机真机或其他渲染器。窄屏证据来自浏览器。

## 复现与许可

在仓库根目录使用已准备好的 Flutter 依赖执行下列命令。测试脚本临时链接 Web 编译的着色器，退出时清理链接。打包脚本会拒绝覆盖已有文件。

```sh
(cd example && flutter build web --release --no-web-resources-cdn --no-wasm-dry-run --no-pub -t lib/liquid_pilot.dart)
dart analyze lib/src/glass_button.dart lib/src/glass_slide_to_confirm.dart lib/src/liquid_backdrop.dart example/lib/liquid_pilot.dart test/liquid_pilot_test.dart
tool/liquid_pilot/test_chrome.sh
tool/liquid_pilot/package.sh build/liquid-pilot.zip
```

原作运行页为 [Button](https://liquidglass.onemorethink.dev/docs/button) 和 [Slide to Confirm](https://liquidglass.onemorethink.dev/docs/slide-to-confirm)。参考代码固定在 `ce60ac1563d41a28db965233eeb793e6608b7774` 的 [engine.ts](https://github.com/bilalgursen/liquid-glass/blob/ce60ac1563d41a28db965233eeb793e6608b7774/src/components/liquid-glass/engine.ts)、[glass-layer.tsx](https://github.com/bilalgursen/liquid-glass/blob/ce60ac1563d41a28db965233eeb793e6608b7774/src/components/liquid-glass/glass-layer.tsx)、[Button](https://github.com/bilalgursen/liquid-glass/blob/ce60ac1563d41a28db965233eeb793e6608b7774/src/components/liquid-glass/glass-button.tsx) 和 [Slide](https://github.com/bilalgursen/liquid-glass/blob/ce60ac1563d41a28db965233eeb793e6608b7774/src/components/liquid-glass/glass-slide-to-confirm.tsx)。保留 [MIT 许可](licenses/liquid-glass-MIT.txt) 及 [Geist 字体许可](../example/assets/geist/OFL.txt)，随试玩包分发。
