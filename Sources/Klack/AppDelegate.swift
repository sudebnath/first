import Cocoa

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var soundEngine: SoundEngine!
    private var keyMonitor: KeyTapMonitor!
    private var statusBarController: StatusBarController!
    private var permissionWaitSeconds: Double = 0
    private var didShowPermissionReminder = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        soundEngine = SoundEngine()
        keyMonitor = KeyTapMonitor { [weak self] category in
            self?.soundEngine.play(category)
        }
        statusBarController = StatusBarController(soundEngine: soundEngine, keyMonitor: keyMonitor)

        // Plays a click a moment after launch, independent of key monitoring,
        // so it's obvious whether the audio path itself works (as opposed to
        // Accessibility permission blocking key events from ever arriving).
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
            self?.soundEngine.play(.normal)
        }

        if keyMonitor.isAccessibilityTrusted {
            if !keyMonitor.start() {
                showEventTapFailureAlert()
            }
        } else {
            // Prompts the user via System Settings > Privacy & Security > Accessibility.
            keyMonitor.requestAccessibilityPermission()
            waitForAccessibilityPermission()
        }
    }

    private func waitForAccessibilityPermission() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            guard let self = self else { return }
            self.permissionWaitSeconds += 1

            if self.keyMonitor.isAccessibilityTrusted {
                if !self.keyMonitor.start() {
                    self.showEventTapFailureAlert()
                }
                return
            }

            if self.permissionWaitSeconds == 20 && !self.didShowPermissionReminder {
                self.didShowPermissionReminder = true
                self.showPermissionReminderAlert()
            }

            self.waitForAccessibilityPermission()
        }
    }

    private func showPermissionReminderAlert() {
        let alert = NSAlert()
        alert.messageText = "Klack needs Accessibility access"
        alert.informativeText = "Klack can't hear your keystrokes yet. Open System Settings > Privacy & Security > Accessibility and turn Klack on (if it's already checked, uncheck it and check it again, then relaunch Klack)."
        alert.alertStyle = .warning
        alert.addButton(withTitle: "Open Accessibility Settings")
        alert.addButton(withTitle: "Later")
        if alert.runModal() == .alertFirstButtonReturn {
            let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
            NSWorkspace.shared.open(url)
        }
    }

    private func showEventTapFailureAlert() {
        let alert = NSAlert()
        alert.messageText = "Klack couldn't start listening"
        alert.informativeText = "Accessibility access looks granted, but Klack still couldn't monitor key presses. Try removing Klack from System Settings > Privacy & Security > Accessibility, then relaunch it and grant access again."
        alert.alertStyle = .critical
        alert.runModal()
    }

    func applicationWillTerminate(_ notification: Notification) {
        keyMonitor.stop()
    }
}
