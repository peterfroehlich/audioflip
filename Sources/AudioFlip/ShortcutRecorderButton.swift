import AppKit
import Carbon.HIToolbox

/// A button that records a single key combination when clicked.
/// Requires at least one modifier so the shortcut can't clobber a bare key.
final class ShortcutRecorderButton: NSButton {

    /// Called when the recorded shortcut changes (nil == cleared).
    var onChange: ((Settings.HotKey?) -> Void)?

    private var recording = false
    private var hotKey: Settings.HotKey? {
        didSet { updateTitle() }
    }

    init(hotKey: Settings.HotKey?) {
        super.init(frame: .zero)
        self.hotKey = hotKey
        setButtonType(.momentaryPushIn)
        bezelStyle = .rounded
        target = self
        action = #selector(startRecording)
        widthAnchor.constraint(greaterThanOrEqualToConstant: 160).isActive = true
        updateTitle()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) not used") }

    /// Reset to the unset state without firing onChange.
    func clear() {
        hotKey = nil
    }

    // MARK: - Recording

    @objc private func startRecording() {
        recording = true
        updateTitle()
        window?.makeFirstResponder(self)
    }

    private func stopRecording() {
        recording = false
        updateTitle()
    }

    override var acceptsFirstResponder: Bool { true }

    override func resignFirstResponder() -> Bool {
        if recording { stopRecording() }
        return super.resignFirstResponder()
    }

    /// While recording, intercept combos that would otherwise be swallowed by menu
    /// key-equivalents (⌘Q, ⌘W, …) before they ever reach keyDown.
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        guard recording else { return super.performKeyEquivalent(with: event) }
        keyDown(with: event)
        return true
    }

    override func keyDown(with event: NSEvent) {
        guard recording else {
            super.keyDown(with: event)
            return
        }

        // Escape cancels; Delete clears the shortcut entirely.
        if event.keyCode == UInt16(kVK_Escape) {
            stopRecording()
            return
        }
        if event.keyCode == UInt16(kVK_Delete) || event.keyCode == UInt16(kVK_ForwardDelete) {
            hotKey = nil
            stopRecording()
            onChange?(nil)
            return
        }

        let mods = event.modifierFlags.intersection([.command, .option, .control, .shift])
        guard !mods.isEmpty else {
            NSSound.beep() // need a modifier
            return
        }

        let display = Self.symbols(for: mods) + Self.keyLabel(for: event)
        let recorded = Settings.HotKey(keyCode: Int(event.keyCode), modifiers: mods, display: display)
        hotKey = recorded
        stopRecording()
        onChange?(recorded)
    }

    // MARK: - Display

    private func updateTitle() {
        if recording {
            title = "Type shortcut…"
        } else if let hotKey, !hotKey.display.isEmpty {
            title = hotKey.display
        } else {
            title = "Click to record"
        }
    }

    private static func symbols(for mods: NSEvent.ModifierFlags) -> String {
        var out = ""
        if mods.contains(.control) { out += "⌃" }
        if mods.contains(.option) { out += "⌥" }
        if mods.contains(.shift) { out += "⇧" }
        if mods.contains(.command) { out += "⌘" }
        return out
    }

    private static func keyLabel(for event: NSEvent) -> String {
        if let special = specialKeys[Int(event.keyCode)] { return special }
        let chars = event.charactersIgnoringModifiers ?? ""
        return chars.uppercased()
    }

    private static let specialKeys: [Int: String] = [
        kVK_Return: "↩", kVK_Tab: "⇥", kVK_Space: "Space",
        kVK_ANSI_KeypadEnter: "⌤",
        kVK_LeftArrow: "←", kVK_RightArrow: "→",
        kVK_UpArrow: "↑", kVK_DownArrow: "↓",
        kVK_Home: "↖", kVK_End: "↘",
        kVK_PageUp: "⇞", kVK_PageDown: "⇟",
        kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4",
        kVK_F5: "F5", kVK_F6: "F6", kVK_F7: "F7", kVK_F8: "F8",
        kVK_F9: "F9", kVK_F10: "F10", kVK_F11: "F11", kVK_F12: "F12",
    ]
}
