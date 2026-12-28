// The history window and its keys. `press` is the shortcut: it opens the window, then goes down one
// row per press. When the modifier keys are up again, `onChoose` gets the entries to paste.
// `onFavorites` gets the favorites when the window closes, if they changed.

import AppKit
import Carbon.HIToolbox
import ClipCore

@MainActor
final class HistoryPanel {
    var onChoose: ([Entry]) -> Void = { _ in }
    var onFavorites: (Favorites, _ thumbnails: [Entry.ID: CGImage]) -> Void = { _, _ in }
    private let model = HistoryModel()
    private var panel: KeyPanel?
    private var releaseTimer: Timer?
    private var oldFavorites = Favorites()

    func press(history: [Entry], favorites: Favorites, thumbnails: [Entry.ID: CGImage]) {
        if panel != nil {
            model.picker.move(by: 1)
        } else {
            oldFavorites = favorites
            model.picker = Picker(history: history, favorites: favorites)
            model.thumbnails = thumbnails
            open()
        }
    }

    private func open() {
        let panel = KeyPanel(content: HistoryView.host(model))
        panel.onKey = { [weak self] in self?.handle(key: $0) ?? false }
        // `NSScreen.main` is the screen with the keyboard focus.
        if let area = NSScreen.main?.visibleFrame {
            let size = panel.frame.size
            panel.setFrameOrigin(
                CGPoint(x: area.midX - size.width / 2, y: area.midY - size.height / 2))
        }
        panel.orderFrontRegardless()
        panel.makeKey()
        self.panel = panel

        // Reading the key state also works when the keys go up before the window gets the focus.
        let timer = Timer(timeInterval: 0.02, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                let flags = CGEventSource.flagsState(.combinedSessionState)
                if flags.isDisjoint(with: Config.historyModifiers) { self?.choose() }
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        releaseTimer = timer
    }

    private func close() {
        releaseTimer?.invalidate()
        releaseTimer = nil
        panel?.orderOut(nil)
        panel = nil
        if model.picker.favorites != oldFavorites {
            onFavorites(model.picker.favorites, model.thumbnails)
        }
        model.picker = Picker()
        model.thumbnails = [:]
    }

    private func choose() {
        let result = model.picker.result
        close()
        if !result.isEmpty { onChoose(result) }
    }

    private func handle(key: Int) -> Bool {
        let inFavorites = model.picker.list == .favorites
        switch key {
        case kVK_LeftArrow where inFavorites: model.picker.moveFavorite(by: -1)
        case kVK_RightArrow where inFavorites: model.picker.moveFavorite(by: 1)
        case kVK_DownArrow: model.picker.move(by: 1)
        case kVK_UpArrow: model.picker.move(by: -1)
        case kVK_RightArrow: model.picker.mark()
        case kVK_LeftArrow: model.picker.unmark()
        case Config.favoriteKey.key: model.picker.toggleFavorite()
        case Config.listKey.key: model.picker.switchList()
        case kVK_Return, kVK_ANSI_KeypadEnter: choose()
        // Opt+Cmd+Esc is Force Quit in macOS, so C closes the window too.
        case kVK_ANSI_C, kVK_Escape: close()
        default: return false
        }
        return true
    }
}

/// Takes the keyboard while the app in front stays in front.
private final class KeyPanel: NSPanel {
    var onKey: (Int) -> Bool = { _ in false }

    init(content: NSView) {
        super.init(
            contentRect: CGRect(origin: .zero, size: content.fittingSize),
            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        contentView = content
        level = .popUpMenu
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        backgroundColor = .clear
        isOpaque = false
        hasShadow = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
    }

    override var canBecomeKey: Bool { true }

    // Keys with Cmd arrive here, the others in `keyDown`.
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        event.type == .keyDown && onKey(Int(event.keyCode))
    }

    override func keyDown(with event: NSEvent) {
        _ = onKey(Int(event.keyCode))
    }
}
