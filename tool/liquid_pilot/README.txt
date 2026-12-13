Liquid Glass   ·   Button / Slide to Confirm · Tabs / Switch / Select

请先完整解压，保留 web 文件夹。需要 Python 3.8+ 和现代浏览器。
macOS 双击 Start.command。如系统阻止脚本，打开终端，进入解压目录运行 python3 launch.py
Windows 在解压目录运行 py -3 launch.py
Linux 运行 python3 launch.py

启动器会自动打开本机 127.0.0.1 的随机端口。没有自动打开时，请复制终端里的网址到 Chrome。
无需 Flutter、Tailscale 或外网。不要直接双击 web/index.html。
退出时关闭网页，在终端按 Ctrl+C。

Play 可以悬停、按下、往外拉再松手。普通点击会让下方计数加一。
按住白色圆钮向右滑，半途松手会弹回。拉到底显示 Stopped，2.6 秒后自动重置。
Snooze 可以重置滑块，这只是一个闹钟界面示例，不会设置系统闹钟。
Tab 切换焦点，方向键分步，Home 回到起点，End 确认。
底部图标从左到右为亮暗切换、测试网格、折射、减弱动效、重置滑块。

许可见随附的 liquid-glass-MIT.txt、Geist-OFL.txt 和 web/assets/NOTICES。

首页可以按住、拖动时间段，或用左右键切换。通知开关可拖动、点击、按空格切换。
点开 Delivery，用上下键选择、回车确认、Esc 取消。底部文字按钮切换到上一版演示并可返回。
