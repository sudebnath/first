import Cocoa
import ApplicationServices

/// Listens system-wide for key-down events using a Quartz event tap and
/// reports a coarse sound category for each key press. Requires the user to
/// grant Accessibility permission (System Settings > Privacy & Security >
/// Accessibility) since it observes keystrokes outside the app's own window.
final class KeyTapMonitor {
    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private let onKeyEvent: (KeySoundCategory) -> Void

    /// Master on/off switch, toggled from the menu bar.
    var isEnabled: Bool = true

    init(onKeyEvent: @escaping (KeySoundCategory) -> Void) {
        self.onKeyEvent = onKeyEvent
    }

    var isAccessibilityTrusted: Bool {
        AXIsProcessTrusted()
    }

    /// Shows the system prompt asking the user to grant Accessibility access.
    @discardableResult
    func requestAccessibilityPermission() -> Bool {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        let options: NSDictionary = [key: true]
        return AXIsProcessTrustedWithOptions(options)
    }

    /// Attempts to create the global event tap. Returns false if it could
    /// not be created (almost always a missing/stale Accessibility grant),
    /// so the caller can surface that to the user instead of failing silently.
    @discardableResult
    func start() -> Bool {
        guard eventTap == nil else { return true }

        let eventMask: CGEventMask = 1 << CGEventType.keyDown.rawValue
        let refcon = Unmanaged.passUnretained(self).toOpaque()

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .listenOnly,
            eventsOfInterest: eventMask,
            callback: { _, type, event, userInfo in
                if type == .keyDown, let userInfo = userInfo {
                    let monitor = Unmanaged<KeyTapMonitor>.fromOpaque(userInfo).takeUnretainedValue()
                    monitor.handleKeyDown(event)
                }
                return Unmanaged.passRetained(event)
            },
            userInfo: refcon
        ) else {
            NSLog("Klack: could not create event tap. Is Accessibility access granted?")
            return false
        }

        eventTap = tap
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        runLoopSource = source
        CFRunLoopAddSource(CFRunLoopGetCurrent(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        return true
    }

    func stop() {
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetCurrent(), source, .commonModes)
        }
        eventTap = nil
        runLoopSource = nil
    }

    private func handleKeyDown(_ event: CGEvent) {
        guard isEnabled else { return }
        let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
        let category = KeySoundCategory.from(keyCode: keyCode)
        DispatchQueue.main.async { [onKeyEvent] in
            onKeyEvent(category)
        }
    }
}
