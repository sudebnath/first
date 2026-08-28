import Cocoa

/// Builds and owns the menu bar (status item) UI: enable/disable toggle,
/// sound style picker, volume picker, and quit.
final class StatusBarController: NSObject {
    private let statusItem: NSStatusItem
    private let soundEngine: SoundEngine
    private let keyMonitor: KeyTapMonitor

    private let volumeLevels: [Float] = [0.25, 0.5, 0.75, 1.0]

    init(soundEngine: SoundEngine, keyMonitor: KeyTapMonitor) {
        self.soundEngine = soundEngine
        self.keyMonitor = keyMonitor
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        super.init()

        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "keyboard", accessibilityDescription: "Klack")
        }
        statusItem.menu = buildMenu()
    }

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()

        let enabledItem = NSMenuItem(title: "Enabled", action: #selector(toggleEnabled(_:)), keyEquivalent: "")
        enabledItem.target = self
        enabledItem.state = keyMonitor.isEnabled ? .on : .off
        menu.addItem(enabledItem)

        menu.addItem(.separator())

        let styleItem = NSMenuItem(title: "Sound", action: nil, keyEquivalent: "")
        menu.setSubmenu(buildStyleSubmenu(), for: styleItem)
        menu.addItem(styleItem)

        let volumeItem = NSMenuItem(title: "Volume", action: nil, keyEquivalent: "")
        menu.setSubmenu(buildVolumeSubmenu(), for: volumeItem)
        menu.addItem(volumeItem)

        menu.addItem(.separator())

        let aboutItem = NSMenuItem(title: "About Klack", action: #selector(showAbout), keyEquivalent: "")
        aboutItem.target = self
        menu.addItem(aboutItem)

        let quitItem = NSMenuItem(title: "Quit Klack", action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        return menu
    }

    private func buildStyleSubmenu() -> NSMenu {
        let submenu = NSMenu()
        for style in SoundStyle.allCases {
            let item = NSMenuItem(title: style.displayName, action: #selector(selectStyle(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = style
            item.state = soundEngine.style == style ? .on : .off
            submenu.addItem(item)
        }
        return submenu
    }

    private func buildVolumeSubmenu() -> NSMenu {
        let submenu = NSMenu()
        for level in volumeLevels {
            let item = NSMenuItem(title: "\(Int(level * 100))%", action: #selector(selectVolume(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = level
            item.state = soundEngine.volume == level ? .on : .off
            submenu.addItem(item)
        }
        return submenu
    }

    @objc private func toggleEnabled(_ sender: NSMenuItem) {
        keyMonitor.isEnabled.toggle()
        sender.state = keyMonitor.isEnabled ? .on : .off
    }

    @objc private func selectStyle(_ sender: NSMenuItem) {
        guard let style = sender.representedObject as? SoundStyle else { return }
        soundEngine.style = style
        statusItem.menu = buildMenu()
    }

    @objc private func selectVolume(_ sender: NSMenuItem) {
        guard let level = sender.representedObject as? Float else { return }
        soundEngine.volume = level
        statusItem.menu = buildMenu()
    }

    @objc private func showAbout() {
        let alert = NSAlert()
        alert.messageText = "Klack (simple edition)"
        alert.informativeText = "A tiny, unofficial, open-source take on tryklack.com — plays synthesized mechanical-keyboard clicks as you type. Not affiliated with the original Klack."
        alert.alertStyle = .informational
        alert.runModal()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
