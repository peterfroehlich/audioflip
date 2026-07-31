import AppKit

/// Preferences: an ordered list of output-device slots (2+ supported) plus a launch-at-login toggle.
final class PreferencesWindowController: NSWindowController, NSWindowDelegate {

    /// Invoked when the Flip button is pressed. Set by the owner (AppDelegate).
    var onFlip: (() -> Void)?

    /// Invoked when the global shortcut changes (nil == cleared). Set by AppDelegate.
    var onHotKeyChange: ((Settings.HotKey?) -> Void)?

    private var devices: [AudioDevice] = []
    private var slotPopups: [NSPopUpButton] = []
    private var slotIndicators: [NSTextField] = []

    private let slotsStack = NSStackView()
    private var loginCheckbox: NSButton!
    private var shortcutRecorder: ShortcutRecorderButton!

    init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 380, height: 380),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false)
        window.title = "AudioFlip Preferences"
        window.center()
        super.init(window: window)
        window.delegate = self
        buildUI()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) not used") }

    // MARK: - Lifecycle

    override func showWindow(_ sender: Any?) {
        reloadDevices()
        rebuildSlots()
        loginCheckbox.state = LoginItem.isEnabled ? .on : .off
        super.showWindow(sender)
    }

    // MARK: - UI construction

    private func buildUI() {
        guard let content = window?.contentView else { return }

        let root = NSStackView()
        root.orientation = .vertical
        root.alignment = .leading
        root.spacing = 12
        root.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(root)

        NSLayoutConstraint.activate([
            root.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20),
            root.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20),
            root.topAnchor.constraint(equalTo: content.topAnchor, constant: 20),
            root.bottomAnchor.constraint(lessThanOrEqualTo: content.bottomAnchor, constant: -20),
        ])

        let heading = NSTextField(labelWithString: "Devices to flip between (in order):")
        heading.font = .boldSystemFont(ofSize: 13)
        root.addArrangedSubview(heading)

        slotsStack.orientation = .vertical
        slotsStack.alignment = .leading
        slotsStack.spacing = 6
        root.addArrangedSubview(slotsStack)

        let slotButtons = NSStackView()
        slotButtons.orientation = .horizontal
        slotButtons.spacing = 8
        let addButton = NSButton(title: "Add Device", target: self, action: #selector(addSlot))
        let removeButton = NSButton(title: "Remove Last", target: self, action: #selector(removeSlot))
        let flipButton = NSButton(title: "Flip", target: self, action: #selector(flipPressed))
        slotButtons.addArrangedSubview(addButton)
        slotButtons.addArrangedSubview(removeButton)
        slotButtons.addArrangedSubview(flipButton)
        root.addArrangedSubview(slotButtons)

        let sep = NSBox()
        sep.boxType = .separator
        sep.translatesAutoresizingMaskIntoConstraints = false
        root.addArrangedSubview(sep)
        sep.widthAnchor.constraint(equalTo: root.widthAnchor).isActive = true

        let shortcutRow = NSStackView()
        shortcutRow.orientation = .horizontal
        shortcutRow.spacing = 8
        let shortcutLabel = NSTextField(labelWithString: "Flip shortcut:")
        shortcutRecorder = ShortcutRecorderButton(hotKey: Settings.hotKey)
        shortcutRecorder.onChange = { [weak self] hotKey in
            Settings.hotKey = hotKey
            self?.onHotKeyChange?(hotKey)
        }
        let clearButton = NSButton(title: "Clear", target: self, action: #selector(clearShortcut))
        shortcutRow.addArrangedSubview(shortcutLabel)
        shortcutRow.addArrangedSubview(shortcutRecorder)
        shortcutRow.addArrangedSubview(clearButton)
        root.addArrangedSubview(shortcutRow)

        let sep2 = NSBox()
        sep2.boxType = .separator
        sep2.translatesAutoresizingMaskIntoConstraints = false
        root.addArrangedSubview(sep2)
        sep2.widthAnchor.constraint(equalTo: root.widthAnchor).isActive = true

        loginCheckbox = NSButton(
            checkboxWithTitle: "Launch AudioFlip at login",
            target: self, action: #selector(toggleLogin))
        root.addArrangedSubview(loginCheckbox)

        let version = NSTextField(labelWithString: "AudioFlip \(AppInfo.displayVersion)")
        version.font = .systemFont(ofSize: 11)
        version.textColor = .secondaryLabelColor
        version.isSelectable = true // so the version can be copied into a bug report
        root.addArrangedSubview(version)
    }

    @objc private func clearShortcut() {
        Settings.hotKey = nil
        shortcutRecorder.clear()
        onHotKeyChange?(nil)
    }

    /// Reset the recorder display without firing callbacks (used when a combo is rejected).
    func clearShortcutUI() {
        shortcutRecorder.clear()
    }

    // MARK: - Slots

    private func reloadDevices() {
        // Sort the picker menu alphabetically for easy scanning. This is display-only —
        // the flip cycle order is the slot order in Settings.deviceUIDs, unaffected.
        devices = AudioDeviceManager.outputDevices()
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        // Remember names of currently-connected devices so missing ones still display by name.
        var names = Settings.deviceNames
        for device in devices { names[device.uid] = device.name }
        Settings.deviceNames = names
    }

    /// Rebuild slot popups from persisted UIDs (minimum two slots).
    private func rebuildSlots() {
        slotPopups.forEach { $0.removeFromSuperview() }
        slotPopups.removeAll()
        slotIndicators.removeAll()
        slotsStack.arrangedSubviews.forEach { $0.removeFromSuperview() }

        var uids = Settings.deviceUIDs
        while uids.count < 2 { uids.append("") }

        for (index, uid) in uids.enumerated() {
            let row = NSStackView()
            row.orientation = .horizontal
            row.spacing = 8

            let label = NSTextField(labelWithString: "\(index + 1).")
            label.widthAnchor.constraint(equalToConstant: 20).isActive = true
            row.addArrangedSubview(label)

            let popup = NSPopUpButton()
            popup.addItem(withTitle: "— none —")
            for device in devices {
                popup.addItem(withTitle: device.name)
                popup.lastItem?.representedObject = device.uid
            }
            // Select persisted device; keep a placeholder if it is unplugged.
            if let matchIndex = devices.firstIndex(where: { $0.uid == uid }) {
                popup.selectItem(at: matchIndex + 1)
            } else if !uid.isEmpty {
                // Device is configured but not currently connected — keep it in the list by name.
                let known = Settings.deviceNames[uid]
                let title = known.map { "\($0) (unavailable)" } ?? "(unavailable)"
                popup.addItem(withTitle: title)
                popup.lastItem?.representedObject = uid
                popup.selectItem(at: popup.numberOfItems - 1)
            } else {
                popup.selectItem(at: 0)
            }
            popup.target = self
            popup.action = #selector(slotChanged)
            popup.widthAnchor.constraint(greaterThanOrEqualToConstant: 260).isActive = true
            row.addArrangedSubview(popup)

            // Indicator marking the slot whose device is the current default output.
            let indicator = NSTextField(labelWithString: "🔊")
            indicator.toolTip = "Currently active output device"
            indicator.widthAnchor.constraint(equalToConstant: 20).isActive = true
            row.addArrangedSubview(indicator)

            slotPopups.append(popup)
            slotIndicators.append(indicator)
            slotsStack.addArrangedSubview(row)
        }

        updateIndicators()
    }

    /// Refresh the active-device marker from outside (e.g. after a flip). No-op if window hidden.
    func refreshActiveIndicator() {
        guard window?.isVisible == true, !slotPopups.isEmpty else { return }
        updateIndicators()
    }

    /// Show the 🔊 marker on the slot matching the current default output device.
    private func updateIndicators() {
        var activeUID: String? = nil
        if let defaultID = AudioDeviceManager.defaultOutputDevice() {
            activeUID = devices.first { $0.id == defaultID }?.uid
        }
        for (index, popup) in slotPopups.enumerated() {
            let uid = popup.selectedItem?.representedObject as? String ?? ""
            let isActive = !uid.isEmpty && uid == activeUID
            slotIndicators[index].isHidden = !isActive
        }
    }

    @objc private func addSlot() {
        var uids = currentUIDs(includingEmpty: true)
        uids.append("")
        Settings.deviceUIDs = uids
        rebuildSlots()
    }

    @objc private func removeSlot() {
        guard slotPopups.count > 2 else { return } // keep at least two
        var uids = currentUIDs(includingEmpty: true)
        uids.removeLast()
        Settings.deviceUIDs = uids
        clampCurrentIndex(count: uids.count)
        rebuildSlots()
    }

    @objc private func slotChanged() {
        let uids = currentUIDs(includingEmpty: false)
        Settings.deviceUIDs = uids
        clampCurrentIndex(count: uids.count)
        updateIndicators()
    }

    @objc private func flipPressed() {
        onFlip?()
    }

    @objc private func toggleLogin() {
        let wanted = loginCheckbox.state == .on
        if !LoginItem.setEnabled(wanted) {
            // Revert checkbox if the OS rejected the change.
            loginCheckbox.state = LoginItem.isEnabled ? .on : .off
        }
    }

    // MARK: - Helpers

    /// Collect UIDs from current popups. `includingEmpty` keeps blank slots as "".
    private func currentUIDs(includingEmpty: Bool) -> [String] {
        let raw = slotPopups.map { $0.selectedItem?.representedObject as? String ?? "" }
        return includingEmpty ? raw : raw.filter { !$0.isEmpty }
    }

    private func clampCurrentIndex(count: Int) {
        if count == 0 {
            Settings.currentIndex = 0
        } else if Settings.currentIndex >= count {
            Settings.currentIndex = count - 1
        }
    }
}
