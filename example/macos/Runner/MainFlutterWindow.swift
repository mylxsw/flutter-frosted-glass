import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    var windowFrame = self.frame
    windowFrame.size = NSSize(width: 1180, height: 760)
    if let screenFrame = NSScreen.main?.visibleFrame {
      windowFrame.origin = NSPoint(
        x: screenFrame.midX - windowFrame.width / 2,
        y: screenFrame.midY - windowFrame.height / 2,
      )
    }
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
}
