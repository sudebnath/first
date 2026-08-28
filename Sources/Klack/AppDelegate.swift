import Cocoa

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var soundEngine: SoundEngine!
    private var keyMonitor: KeyTapMonitor!
    private var statusBarController: StatusBarController!

    func applicationDidFinishLaunching(_ notification: Notification) {
        soundEngine = SoundEngine()
        keyMonitor = KeyTapMonitor { [weak self] category in
            self?.soundEngine.play(category)
        }
        statusBarController = StatusBarController(soundEngine: soundEngine, keyMonitor: keyMonitor)

        if keyMonitor.isAccessibilityTrusted {
            keyMonitor.start()
        } else {
            // Prompts the user via System Settings > Privacy & Security > Accessibility.
            keyMonitor.requestAccessibilityPermission()
            waitForAccessibilityPermission()
        }
    }

    private func waitForAccessibilityPermission() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            guard let self = self else { return }
            if self.keyMonitor.isAccessibilityTrusted {
                self.keyMonitor.start()
            } else {
                self.waitForAccessibilityPermission()
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        keyMonitor.stop()
    }
}
