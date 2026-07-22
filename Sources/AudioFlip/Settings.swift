import Foundation
import AppKit

/// Persisted config. Stores device UIDs (stable) rather than IDs (volatile).
/// List can hold more than two devices; flip cycles through it in order.
enum Settings {
    private static let defaults = UserDefaults.standard

    private enum Key {
        static let deviceUIDs = "deviceUIDs"
        static let deviceNames = "deviceNames"
        static let currentIndex = "currentIndex"
        static let iconFlipped = "iconFlipped"
        static let hotKeyCode = "hotKeyCode"
        static let hotKeyModifiers = "hotKeyModifiers"
        static let hotKeyDisplay = "hotKeyDisplay"
    }

    /// Configurable global "flip" shortcut. nil keyCode means no shortcut set.
    struct HotKey {
        let keyCode: Int
        let modifiers: NSEvent.ModifierFlags
        let display: String
    }

    /// Ordered UIDs of devices to cycle between.
    static var deviceUIDs: [String] {
        get { defaults.stringArray(forKey: Key.deviceUIDs) ?? [] }
        set { defaults.set(newValue, forKey: Key.deviceUIDs) }
    }

    /// Last-seen display name for each UID, so unplugged devices still show their name.
    static var deviceNames: [String: String] {
        get { defaults.dictionary(forKey: Key.deviceNames) as? [String: String] ?? [:] }
        set { defaults.set(newValue, forKey: Key.deviceNames) }
    }

    /// Index into `deviceUIDs` of the device considered currently active.
    static var currentIndex: Int {
        get { defaults.integer(forKey: Key.currentIndex) }
        set { defaults.set(newValue, forKey: Key.currentIndex) }
    }

    /// Which of the two icon glyphs is showing.
    static var iconFlipped: Bool {
        get { defaults.bool(forKey: Key.iconFlipped) }
        set { defaults.set(newValue, forKey: Key.iconFlipped) }
    }

    /// Global keyboard shortcut for flipping. nil when unset.
    static var hotKey: HotKey? {
        get {
            guard defaults.object(forKey: Key.hotKeyCode) != nil else { return nil }
            return HotKey(
                keyCode: defaults.integer(forKey: Key.hotKeyCode),
                modifiers: NSEvent.ModifierFlags(rawValue: UInt(defaults.integer(forKey: Key.hotKeyModifiers))),
                display: defaults.string(forKey: Key.hotKeyDisplay) ?? "")
        }
        set {
            if let newValue {
                defaults.set(newValue.keyCode, forKey: Key.hotKeyCode)
                defaults.set(Int(newValue.modifiers.rawValue), forKey: Key.hotKeyModifiers)
                defaults.set(newValue.display, forKey: Key.hotKeyDisplay)
            } else {
                defaults.removeObject(forKey: Key.hotKeyCode)
                defaults.removeObject(forKey: Key.hotKeyModifiers)
                defaults.removeObject(forKey: Key.hotKeyDisplay)
            }
        }
    }
}
