import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var prefsController: PreferencesWindowController?
    private let hotKeyManager = HotKeyManager()

    func applicationDidFinishLaunching(_ notification: Notification) {
        hotKeyManager.onHotKey = { [weak self] in self?.flip() }
        applyHotKey(Settings.hotKey)

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.action = #selector(handleClick(_:))
            button.target = self
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        updateIcon()
        updateTooltip()
        AudioDeviceManager.observeDefaultOutputDevice { [weak self] in self?.updateTooltip() }
    }

    // MARK: - Click routing

    @objc private func handleClick(_ sender: NSStatusBarButton) {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp
            || (event?.modifierFlags.contains(.control) ?? false) {
            showMenu()
        } else {
            flip()
        }
    }

    private func showMenu() {
        let menu = NSMenu()
        menu.addItem(withTitle: "Flip", action: #selector(flipAction), keyEquivalent: "")
            .target = self
        menu.addItem(withTitle: "Preferences…", action: #selector(openPreferences), keyEquivalent: ",")
            .target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit", action: #selector(quit), keyEquivalent: "q")
            .target = self

        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil // detach so left-click keeps firing the action
    }

    // MARK: - Actions

    @objc private func flipAction() { flip() }

    private func flip() {
        let uids = Settings.deviceUIDs

        // First-run: nothing configured yet — guide the user to Preferences.
        guard !uids.isEmpty else {
            notifyNeedsSetup()
            openPreferences()
            return
        }

        // Resolve to devices that are actually connected right now.
        let live = uids.compactMap { AudioDeviceManager.device(forUID: $0) }

        // All configured devices unplugged (e.g. notebook off the HDMI dock): nothing to flip to.
        guard !live.isEmpty else {
            NSSound.beep()
            return
        }

        let current = AudioDeviceManager.defaultOutputDevice()
        let currentIndex = live.firstIndex { $0.id == current }

        let nextIndex: Int
        if let currentIndex {
            // Only one configured device is available — already on it, can't flip.
            guard live.count >= 2 else {
                NSSound.beep()
                return
            }
            nextIndex = (currentIndex + 1) % live.count
        } else {
            // Active output isn't one of ours (or only one exists): switch to the first available.
            nextIndex = 0
        }

        if AudioDeviceManager.setDefaultOutputDevice(live[nextIndex].id) {
            Settings.iconFlipped.toggle()
            updateIcon()
            prefsController?.refreshActiveIndicator()
        }
    }

    @objc private func openPreferences() {
        if prefsController == nil {
            prefsController = PreferencesWindowController()
            prefsController?.onFlip = { [weak self] in self?.flip() }
            prefsController?.onHotKeyChange = { [weak self] hotKey in
                guard let self else { return }
                if !self.applyHotKey(hotKey), hotKey != nil {
                    // OS rejected the combo (already claimed). Undo the save and tell the user.
                    Settings.hotKey = nil
                    self.prefsController?.clearShortcutUI()
                    self.notifyHotKeyRejected()
                }
            }
        }
        NSApp.activate(ignoringOtherApps: true)
        prefsController?.showWindow(nil)
        prefsController?.window?.makeKeyAndOrderFront(nil)
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }

    @discardableResult
    private func applyHotKey(_ hotKey: Settings.HotKey?) -> Bool {
        hotKeyManager.register(keyCode: hotKey?.keyCode, modifiers: hotKey?.modifiers ?? [])
    }

    private func notifyHotKeyRejected() {
        NSSound.beep()
        let alert = NSAlert()
        alert.messageText = "Shortcut unavailable"
        alert.informativeText = "That key combination is already in use by another app or the system. Try a different one."
        alert.alertStyle = .warning
        alert.runModal()
    }

    // MARK: - Icon

    private func updateIcon() {
        // Default = arrows on transparent; flipped = filled tile with arrows knocked out.
        statusItem.button?.image = MenuBarIcon.image(inverted: Settings.iconFlipped)
    }

    private func updateTooltip() {
        let name = AudioDeviceManager.defaultOutputDeviceName() ?? "Unknown"
        statusItem.button?.toolTip = "Output: \(name)"
    }

    private func notifyNeedsSetup() {
        let alert = NSAlert()
        alert.messageText = "Pick two output devices first"
        alert.informativeText = "AudioFlip needs at least two available output devices configured in Preferences before it can flip."
        alert.alertStyle = .informational
        alert.runModal()
    }
}
