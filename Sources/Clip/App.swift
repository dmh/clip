// The menu bar icon, its menu, the shortcuts and the permissions.

import AppKit
import ClipCore
import OSLog
import ServiceManagement

let log = Logger(subsystem: "local.clip", category: "app")

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var icon: NSStatusItem?
    private let clipboard = Clipboard()
    private let panel = HistoryPanel()

    func applicationDidFinishLaunching(_ notification: Notification) {
        let icon = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        icon.button?.image = Self.menuIcon()
        let menu = NSMenu()
        menu.delegate = self
        icon.menu = menu
        self.icon = icon

        WindowMover.start()
        for (shortcut, action) in Config.windowShortcuts {
            HotKeys.add(shortcut) {
                if Permission.ask() { WindowMover.perform(action) }
            }
        }

        ImageFiles.removeAll()
        clipboard.start()
        HotKeys.add(Config.historyShortcut) { [clipboard, panel] in
            clipboard.check()
            panel.press(entries: clipboard.history.entries, thumbnails: clipboard.thumbnails)
        }
        panel.onChoose = { [clipboard] entries in
            let pastes = pastes(for: entries)
            guard let first = pastes.first else { return }
            clipboard.put(first)
            guard Permission.ask() else { return }
            Task {
                // The app in front needs a moment to get the keyboard back from the history window.
                try? await Task.sleep(for: .milliseconds(50))
                Clipboard.pressPaste()
                for paste in pastes.dropFirst() {
                    try? await Task.sleep(for: .seconds(Config.pasteInterval))
                    clipboard.put(paste)
                    Clipboard.pressPaste()
                }
                log.notice("pasted \(entries.count) entries in \(pastes.count) steps")
            }
        }

        if CommandLine.arguments.contains("--start-at-login") { StartAtLogin.set(true) }
        let allowed = Permission.ask()
        let access = NSPasteboard.general.accessBehavior.rawValue
        let login = StartAtLogin.isOn
        log.notice(
            """
            started, accessibility allowed: \(allowed), clipboard access: \(access), \
            start at login: \(login)
            """)
    }

    func applicationWillTerminate(_ notification: Notification) {
        ImageFiles.removeAll()
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        if !Permission.accessibility {
            add("Allow Accessibility…", #selector(openAccessibility), to: menu)
        }
        if !Permission.clipboard {
            add("Allow Clipboard Access…", #selector(openClipboardAccess), to: menu)
        }
        if menu.numberOfItems > 0 { menu.addItem(.separator()) }
        add("Pause History", #selector(togglePause), to: menu).state = clipboard.paused ? .on : .off
        add("Clear History", #selector(clearHistory), to: menu)
        menu.addItem(.separator())
        add("Start at Login", #selector(toggleLogin), to: menu).state = StartAtLogin.isOn ? .on : .off
        menu.addItem(
            withTitle: "Quit Clip", action: #selector(NSApplication.terminate), keyEquivalent: "q")
    }

    private static func menuIcon() -> NSImage? {
        let image =
            Bundle.main.url(forResource: "MenuIcon", withExtension: "svg")
            .flatMap(NSImage.init(contentsOf:))
            ?? NSImage(systemSymbolName: "paperclip", accessibilityDescription: nil)
        image?.size = NSSize(width: 18, height: 18)
        image?.isTemplate = true
        image?.accessibilityDescription = "Clip"
        return image
    }

    @discardableResult
    private func add(_ title: String, _ action: Selector, to menu: NSMenu) -> NSMenuItem {
        let item = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
        item.target = self
        return item
    }

    @objc private func openAccessibility() { Permission.openSettings("Privacy_Accessibility") }
    @objc private func openClipboardAccess() { Permission.openSettings("Privacy_Pasteboard") }
    @objc private func clearHistory() { clipboard.clear() }
    @objc private func toggleLogin() { StartAtLogin.set(!StartAtLogin.isOn) }

    @objc private func togglePause() {
        clipboard.paused.toggle()
        icon?.button?.appearsDisabled = clipboard.paused
    }
}

/// Starts this copy of the app at login, so turn it on in the installed one (`make install` does).
@MainActor
enum StartAtLogin {
    static var isOn: Bool { SMAppService.mainApp.status == .enabled }

    static func set(_ on: Bool) {
        do {
            if on {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            log.error("start at login not changed: \(error.localizedDescription, privacy: .public)")
        }
        if on, !isOn { SMAppService.openSystemSettingsLoginItems() }
    }
}

@MainActor
enum Permission {
    static var accessibility: Bool { AXIsProcessTrusted() }

    static var clipboard: Bool {
        let access = NSPasteboard.general.accessBehavior
        return access != .ask && access != .alwaysDeny
    }

    /// Returns true when Accessibility is allowed. If not, macOS shows its permission message.
    static func ask() -> Bool {
        // The value of `kAXTrustedCheckOptionPrompt`, which Swift 6 rejects as a global variable.
        AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
    }

    static func openSettings(_ page: String) {
        let address = "x-apple.systempreferences:com.apple.preference.security?\(page)"
        if let url = URL(string: address) { NSWorkspace.shared.open(url) }
    }
}
