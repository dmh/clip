// Global shortcuts. `HotKeys.add` runs an action when the shortcut is pressed in any app, until
// `HotKeys.remove`. It needs no permission, and the app in front doesn't get the key.

import Carbon.HIToolbox

struct Shortcut: Sendable {
    let key: Int
    /// The key as people see it, for the help window.
    let keyName: String
    let modifiers: Int

    var names: [String] {
        let all = [
            (controlKey, "Control"), (optionKey, "Option"), (shiftKey, "Shift"), (cmdKey, "Command"),
        ]
        return all.filter { modifiers & $0.0 != 0 }.map(\.1) + [keyName]
    }
}

@MainActor
enum HotKeys {
    typealias ID = UInt32

    private static var active: [ID: (reference: EventHotKeyRef, action: () -> Void)] = [:]
    private static var lastID: ID = 0
    private static var handlerInstalled = false
    private static let signature: OSType = 0x434C_4950  // "CLIP"

    @discardableResult
    static func add(_ shortcut: Shortcut, action: @escaping () -> Void) -> ID? {
        installHandler()
        lastID += 1
        var reference: EventHotKeyRef?
        // Exclusive: another app with the same shortcut must not react too.
        let status = RegisterEventHotKey(
            UInt32(shortcut.key), UInt32(shortcut.modifiers),
            EventHotKeyID(signature: signature, id: lastID),
            GetEventDispatcherTarget(), OptionBits(kEventHotKeyExclusive), &reference)
        guard status == noErr, let reference else {
            log.error("shortcut \(shortcut.key) not registered: \(status)")
            return nil
        }
        active[lastID] = (reference, action)
        return lastID
    }

    static func remove(_ id: ID) {
        guard let hotKey = active.removeValue(forKey: id) else { return }
        UnregisterEventHotKey(hotKey.reference)
    }

    private static func installHandler() {
        guard !handlerInstalled else { return }
        handlerInstalled = true
        var pressed = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let status = InstallEventHandler(
            GetEventDispatcherTarget(),
            { _, event, _ in
                var id = EventHotKeyID()
                let status = GetEventParameter(
                    event, EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil,
                    &id)
                guard status == noErr else { return status }
                let number = id.id
                MainActor.assumeIsolated { HotKeys.active[number]?.action() }
                return noErr
            }, 1, &pressed, nil, nil)
        if status != noErr { log.error("shortcut handler not installed: \(status)") }
    }
}
