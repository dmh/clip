// Global shortcuts. `HotKeys.add` runs an action when the shortcut is pressed in any app.
// It needs no permission, and the app in front doesn't get the key.

import Carbon.HIToolbox

struct Shortcut: Sendable {
    let key: Int
    let modifiers: Int
}

@MainActor
enum HotKeys {
    private static var actions: [UInt32: () -> Void] = [:]
    private static var handlerInstalled = false
    private static let signature: OSType = 0x434C_4950  // "CLIP"

    static func add(_ shortcut: Shortcut, action: @escaping () -> Void) {
        installHandler()
        let number = UInt32(actions.count + 1)
        var reference: EventHotKeyRef?
        // Exclusive: another app with the same shortcut must not react too.
        let status = RegisterEventHotKey(
            UInt32(shortcut.key), UInt32(shortcut.modifiers),
            EventHotKeyID(signature: signature, id: number),
            GetEventDispatcherTarget(), OptionBits(kEventHotKeyExclusive), &reference)
        guard status == noErr else {
            log.error("shortcut \(shortcut.key) not registered: \(status)")
            return
        }
        actions[number] = action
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
                MainActor.assumeIsolated { HotKeys.actions[number]?() }
                return noErr
            }, 1, &pressed, nil, nil)
        if status != noErr { log.error("shortcut handler not installed: \(status)") }
    }
}
