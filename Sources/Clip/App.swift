// The menu bar icon, its menu and the shortcuts.

import AppKit
import ClipCore
import OSLog
import ServiceManagement

let log = Logger(subsystem: AppInfo.id, category: "app")

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var icon: NSStatusItem?
    private let clipboard = Clipboard()
    private let favorites = FavoritesStore()
    private let panel = HistoryPanel()
    private let about = SmallWindow("About \(AppInfo.name)")
    private let help = SmallWindow("How Clip Works")
    private let updater = Updater()

    func applicationDidFinishLaunching(_ notification: Notification) {
        OtherClip.quit()

        let icon = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        icon.button?.image = Self.menuIcon()
        let menu = NSMenu()
        menu.delegate = self
        icon.menu = menu
        self.icon = icon

        WindowMover.start()
        WindowShortcuts.start()

        // After a crash or a force quit, the images are still there. The README leaves this rare case out.
        ImageFiles.removeAll()
        clipboard.start()
        favorites.load()
        HotKeys.add(Config.historyShortcut) { [clipboard, favorites, panel] in
            clipboard.check()
            panel.press(
                history: clipboard.history.entries, favorites: favorites.favorites,
                thumbnails: clipboard.thumbnails.merging(favorites.thumbnails) { new, _ in new })
        }
        panel.onFavorites = { [favorites] in favorites.save($0, thumbnails: $1) }
        panel.onChoose = { [clipboard] entries in
            let pastes = pastes(for: entries)
            guard let first = pastes.first else { return }
            clipboard.put(first)
            let front = NSWorkspace.shared.frontmostApplication
            guard Permission.controls(front) else {
                Permission.request(for: front)
                return
            }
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
        let allowed = Permission.controlsSomeApp
        if !allowed { Permission.request() }
        let access = NSPasteboard.general.accessBehavior.rawValue
        let login = StartAtLogin.isOn
        log.notice(
            """
            started version \(AppInfo.version, privacy: .public), accessibility allowed: \(allowed), \
            clipboard access: \(access), start at login: \(login)
            """)
        updater.finish()
    }

    func applicationWillTerminate(_ notification: Notification) {
        ImageFiles.removeAll()
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        if !Permission.controls(nil) {
            add("Allow \(AppInfo.name) to Control Apps…", #selector(requestControl), to: menu)
        }
        if !Permission.clipboard {
            add("Allow Clipboard Access…", #selector(openClipboardAccess), to: menu)
        }
        if menu.numberOfItems > 0 { menu.addItem(.separator()) }
        add("Pause History", #selector(togglePause), to: menu).state = clipboard.paused ? .on : .off
        add("Clear History", #selector(clearHistory), to: menu)
        menu.addItem(.separator())
        add("Start at Login", #selector(toggleLogin), to: menu).state = StartAtLogin.isOn ? .on : .off
        add("Window Shortcuts", #selector(toggleWindowShortcuts), to: menu).state =
            WindowShortcuts.isOn ? .on : .off
        menu.addItem(.separator())
        add("About \(AppInfo.name)", #selector(showAbout), to: menu)
        add("How Clip Works", #selector(showHelp), to: menu)
        // An update would install the released Clip next to Clip Dev.
        if !AppInfo.isDev { add("Check for Updates…", #selector(checkForUpdates), to: menu) }
        menu.addItem(
            withTitle: "Quit \(AppInfo.name)", action: #selector(NSApplication.terminate),
            keyEquivalent: "q")
    }

    private static func menuIcon() -> NSImage? {
        let image =
            Bundle.main.url(forResource: "MenuIcon", withExtension: "svg")
            .flatMap(NSImage.init(contentsOf:))
            ?? NSImage(systemSymbolName: "paperclip", accessibilityDescription: nil)
        image?.size = NSSize(width: 18, height: 18)
        image?.isTemplate = true
        let icon = AppInfo.isDev ? image.map(orange) : image
        icon?.accessibilityDescription = AppInfo.name
        return icon
    }

    private static func orange(_ image: NSImage) -> NSImage {
        NSImage(size: image.size, flipped: false) { area in
            image.draw(in: area)
            NSColor.systemOrange.set()
            area.fill(using: .sourceAtop)
            return true
        }
    }

    @discardableResult
    private func add(_ title: String, _ action: Selector, to menu: NSMenu) -> NSMenuItem {
        let item = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
        item.target = self
        return item
    }

    @objc private func requestControl() { Permission.request() }
    @objc private func openClipboardAccess() { Permission.openSettings("Privacy_Pasteboard") }
    @objc private func clearHistory() { clipboard.clear() }
    @objc private func toggleWindowShortcuts() { WindowShortcuts.set(!WindowShortcuts.isOn) }
    @objc private func toggleLogin() { StartAtLogin.set(!StartAtLogin.isOn) }
    @objc private func showAbout() { about.show(AboutView(close: about.close)) }
    @objc private func checkForUpdates() { updater.check() }

    @objc private func showHelp() {
        help.show(HelpView(windowShortcutsOn: WindowShortcuts.isOn, close: help.close))
    }

    @objc private func togglePause() {
        clipboard.paused.toggle()
        icon?.button?.appearsDisabled = clipboard.paused
    }
}

/// The shortcuts that move windows. They are off until the user turns them on, so other apps can use the keys.
@MainActor
enum WindowShortcuts {
    private static let key = "windowShortcuts"
    private static var ids: [HotKeys.ID] = []

    static var isOn: Bool { UserDefaults.standard.bool(forKey: key) }

    static func start() {
        ids.forEach(HotKeys.remove)
        ids = []
        guard isOn else { return }
        ids = Config.windowShortcuts.compactMap { shortcut, action in
            HotKeys.add(shortcut) {
                let front = NSWorkspace.shared.frontmostApplication
                if Permission.controls(front) {
                    WindowMover.perform(action)
                } else {
                    Permission.request(for: front)
                }
            }
        }
    }

    static func set(_ on: Bool) {
        UserDefaults.standard.set(on, forKey: key)
        start()
        log.notice("window shortcuts on: \(on), registered: \(ids.count)")
    }
}

/// Starts this copy of the app at login. `install.sh` turns it on, but not when it updates Clip.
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
