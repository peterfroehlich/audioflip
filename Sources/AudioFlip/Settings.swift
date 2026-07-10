import Foundation

/// Persisted config. Stores device UIDs (stable) rather than IDs (volatile).
/// List can hold more than two devices; flip cycles through it in order.
enum Settings {
    private static let defaults = UserDefaults.standard

    private enum Key {
        static let deviceUIDs = "deviceUIDs"
        static let deviceNames = "deviceNames"
        static let currentIndex = "currentIndex"
        static let iconFlipped = "iconFlipped"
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
}
