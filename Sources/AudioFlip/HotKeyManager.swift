import AppKit
import Carbon.HIToolbox

/// Registers a single system-wide hotkey via Carbon's RegisterEventHotKey.
/// Chosen over NSEvent global monitors because it fires without the app needing
/// Accessibility permission, and it swallows the key combo from other apps.
final class HotKeyManager {

    /// Called on the main thread each time the registered hotkey is pressed.
    var onHotKey: (() -> Void)?

    private var hotKeyRef: EventHotKeyRef?
    private var eventHandler: EventHandlerRef?
    private let signature: OSType = 0x4146_4C50 // 'AFLP'

    init() {
        installHandler()
    }

    deinit {
        unregister()
        if let eventHandler { RemoveEventHandler(eventHandler) }
    }

    // MARK: - Registration

    /// Register the given key. Passing nil (or an unset shortcut) just clears any existing one.
    /// Returns false only when a real key was given but the OS rejected it (e.g. combo already
    /// claimed by another app) — clearing always succeeds.
    @discardableResult
    func register(keyCode: Int?, modifiers: NSEvent.ModifierFlags) -> Bool {
        unregister()
        guard let keyCode else { return true }

        var ref: EventHotKeyRef?
        let hotKeyID = EventHotKeyID(signature: signature, id: 1)
        let status = RegisterEventHotKey(
            UInt32(keyCode),
            carbonModifiers(from: modifiers),
            hotKeyID,
            GetEventDispatcherTarget(),
            0,
            &ref)
        guard status == noErr else { return false }
        hotKeyRef = ref
        return true
    }

    func unregister() {
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
            self.hotKeyRef = nil
        }
    }

    // MARK: - Carbon plumbing

    private func installHandler() {
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed))

        let selfPtr = Unmanaged.passUnretained(self).toOpaque()
        InstallEventHandler(
            GetEventDispatcherTarget(),
            { _, event, userData in
                guard let userData else { return noErr }
                let manager = Unmanaged<HotKeyManager>.fromOpaque(userData).takeUnretainedValue()

                var pressedID = EventHotKeyID()
                GetEventParameter(
                    event,
                    EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID),
                    nil,
                    MemoryLayout<EventHotKeyID>.size,
                    nil,
                    &pressedID)

                if pressedID.signature == manager.signature {
                    DispatchQueue.main.async { manager.onHotKey?() }
                }
                return noErr
            },
            1,
            &eventType,
            selfPtr,
            &eventHandler)
    }

    private func carbonModifiers(from flags: NSEvent.ModifierFlags) -> UInt32 {
        var result: UInt32 = 0
        if flags.contains(.command) { result |= UInt32(cmdKey) }
        if flags.contains(.option) { result |= UInt32(optionKey) }
        if flags.contains(.control) { result |= UInt32(controlKey) }
        if flags.contains(.shift) { result |= UInt32(shiftKey) }
        return result
    }
}
