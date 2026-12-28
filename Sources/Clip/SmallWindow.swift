// A window with one SwiftUI view, for the help, the permission steps and the updates. `show` again puts
// another view into the same window.

import AppKit
import SwiftUI

@MainActor
final class SmallWindow {
    private var window: NSWindow?

    var isVisible: Bool { window?.isVisible ?? false }

    func show(_ title: String, level: NSWindow.Level = .normal, _ view: some View) {
        let window = self.window ?? NSWindow(
            contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: false)
        let isNew = self.window == nil
        self.window = window
        window.title = title
        window.isReleasedWhenClosed = false
        window.level = level
        let content = NSHostingView(rootView: view)
        window.contentView = content
        window.setContentSize(content.fittingSize)
        if isNew { window.center() }
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    func close() { window?.close() }
}
