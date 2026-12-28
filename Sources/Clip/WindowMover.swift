// Moves the focused window of the app in front, through the Accessibility API.
// `WindowMover.perform` does nothing for full-screen windows, sheets and apps that don't answer.

import AppKit
import ApplicationServices
import ClipCore

@MainActor
enum WindowMover {
    static func start() {
        // On the system-wide element, the timeout counts for every request of this app.
        AXUIElementSetMessagingTimeout(AXUIElementCreateSystemWide(), Config.windowTimeout)
    }

    static func perform(_ action: WindowAction) {
        guard let front = NSWorkspace.shared.frontmostApplication else { return }
        let name = front.localizedName ?? "unknown app"
        let app = AXUIElementCreateApplication(front.processIdentifier)
        guard let window = app.element(kAXFocusedWindowAttribute), let before = window.frame else {
            log.notice("\(action.rawValue, privacy: .public): no window in \(name, privacy: .public)")
            return
        }
        guard window.value("AXFullScreen") as? Bool != true,
            window.value(kAXRoleAttribute) as? String != kAXSheetRole
        else {
            log.notice("\(action.rawValue, privacy: .public): skipped \(name, privacy: .public)")
            return
        }

        let displays = NSScreen.screens.map { Display(frame: $0.frame, visible: $0.visibleFrame) }
        // The first screen is the main display: both coordinate systems start there.
        guard let height = displays.first?.frame.height,
            let new = newFrame(
                for: action, window: flipped(before, mainDisplayHeight: height), displays: displays,
                centerGap: Config.centerGap)
        else { return }

        let target = flipped(new.frame, mainDisplayHeight: height)
        withoutEnhancedInterface(app) {
            // The old display can limit the first size, so set it again after the move.
            window.set(size: target.size)
            window.set(origin: target.origin)
            window.set(size: target.size)
            if let result = window.frame, result.size != target.size {
                let inside = keepInside(
                    flipped(result, mainDisplayHeight: height), new.display.visible)
                window.set(origin: flipped(inside, mainDisplayHeight: height).origin)
            }
        }
        let after = window.frame ?? .null
        log.notice(
            """
            \(action.rawValue, privacy: .public) \(name, privacy: .public): \
            from \(before.debugDescription, privacy: .public) \
            to \(target.debugDescription, privacy: .public), \
            result \(after.debugDescription, privacy: .public)
            """)
    }

    /// With this attribute on, some apps animate each change and end in the wrong place.
    private static func withoutEnhancedInterface(_ app: AXUIElement, _ change: () -> Void) {
        let name = "AXEnhancedUserInterface"
        let wasOn = app.value(name) as? Bool == true
        if wasOn { AXUIElementSetAttributeValue(app, name as CFString, kCFBooleanFalse) }
        change()
        if wasOn { AXUIElementSetAttributeValue(app, name as CFString, kCFBooleanTrue) }
    }
}

extension AXUIElement {
    fileprivate func value(_ name: String) -> CFTypeRef? {
        var value: CFTypeRef?
        let status = AXUIElementCopyAttributeValue(self, name as CFString, &value)
        return status == .success ? value : nil
    }

    fileprivate func element(_ name: String) -> AXUIElement? {
        guard let value = value(name), CFGetTypeID(value) == AXUIElementGetTypeID() else {
            return nil
        }
        return (value as! AXUIElement)
    }

    fileprivate var frame: CGRect? {
        var origin = CGPoint.zero
        var size = CGSize.zero
        guard let first = value(kAXPositionAttribute), CFGetTypeID(first) == AXValueGetTypeID(),
            let second = value(kAXSizeAttribute), CFGetTypeID(second) == AXValueGetTypeID(),
            AXValueGetValue(first as! AXValue, .cgPoint, &origin),
            AXValueGetValue(second as! AXValue, .cgSize, &size)
        else { return nil }
        return CGRect(origin: origin, size: size)
    }

    fileprivate func set(origin: CGPoint) {
        var origin = origin
        guard let value = AXValueCreate(.cgPoint, &origin) else { return }
        AXUIElementSetAttributeValue(self, kAXPositionAttribute as CFString, value)
    }

    fileprivate func set(size: CGSize) {
        var size = size
        guard let value = AXValueCreate(.cgSize, &size) else { return }
        AXUIElementSetAttributeValue(self, kAXSizeAttribute as CFString, value)
    }
}
