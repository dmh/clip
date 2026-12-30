// `Clipboard` watches for new copies, keeps them in the history, and puts entries back.
// `Clipboard.pressPaste` sends Cmd+V to the app in front, which needs the Accessibility permission. In a window of
// Clip, it pastes without a key.

import AppKit
import Carbon.HIToolbox
import ClipCore

enum Copy {
    case text(String)
    case image(Data, isPNG: Bool)

    init?(_ pasteboard: NSPasteboard) {
        switch kindToSave(types: pasteboard.types?.map(\.rawValue) ?? []) {
        case .text:
            guard let text = pasteboard.string(forType: .string), !text.isEmpty,
                text.utf8.count <= Config.longestText
            else { return nil }
            self = .text(text)
        case .png:
            guard let data = pasteboard.data(forType: .png) else { return nil }
            self = .image(data, isPNG: true)
        case .tiff:
            guard let data = pasteboard.data(forType: .tiff) else { return nil }
            self = .image(data, isPNG: false)
        case nil:
            return nil
        }
    }
}

@MainActor
final class Clipboard {
    var paused = false
    private(set) var history = History(limits: Config.history)
    private(set) var thumbnails: [Entry.ID: CGImage] = [:]
    private let pasteboard: NSPasteboard
    private var seen = -1
    private var timer: Timer?

    init(_ pasteboard: NSPasteboard = .general) {
        self.pasteboard = pasteboard
    }

    func start() {
        // macOS sends no event for a new copy.
        let timer = Timer(timeInterval: Config.clipboardInterval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.check() }
        }
        timer.tolerance = Config.clipboardInterval / 5
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
        check()
    }

    func check() {
        guard pasteboard.changeCount != seen else { return }
        seen = pasteboard.changeCount
        guard !paused, let copy = Copy(pasteboard) else { return }
        let app = NSWorkspace.shared.frontmostApplication?.localizedName
        switch copy {
        case .text(let text):
            save(.text(text), app: app)
        case .image(let data, let isPNG):
            Task {
                let image = await Task.detached { DecodedImage(data, isPNG: isPNG) }.value
                guard let image else {
                    log.error("image not readable, \(data.count) bytes")
                    return
                }
                let id = save(
                    .image(png: image.png, width: image.width, height: image.height), app: app)
                thumbnails[id] = image.thumbnail
            }
        }
    }

    func clear() {
        history.clear()
        thumbnails = [:]
        ImageFiles.removeAll()
    }

    func put(_ paste: Paste) {
        pasteboard.clearContents()
        switch paste {
        case .text(let text):
            pasteboard.setString(text, forType: .string)
        case .images(let entries):
            if entries.count == 1, case .image(let png, _, _) = entries[0].content {
                pasteboard.setData(png, forType: .png)
            } else {
                // The clipboard can't hold several plain images that apps read, but it can hold files. An app
                // that takes images but no files may get only the first one, or nothing.
                pasteboard.writeObjects(entries.compactMap(ImageFiles.write) as [NSURL])
            }
        }
        seen = pasteboard.changeCount
    }

    /// `window` is the window of Clip that has the keyboard. Nil: another app has it.
    static func pressPaste(in window: NSWindow?) {
        if let window {
            // macOS 27.3 drops a key that Clip sends to itself. Only the system log says so: "EventQuarantine: drop".
            window.firstResponder?.tryToPerform(#selector(NSText.paste), with: nil)
            return
        }
        for isDown in [true, false] {
            // The key position, not the letter: Cmd with it is "paste" in non-Latin layouts too.
            let event = CGEvent(
                keyboardEventSource: nil, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: isDown)
            event?.flags = .maskCommand
            // Not `.cghidEventTap`: macOS 27.3 refuses it from an app that may control only some apps.
            event?.post(tap: .cgSessionEventTap)
        }
    }

    @discardableResult
    private func save(_ content: Entry.Content, app: String?) -> Entry.ID {
        let id = history.add(content, date: .now, app: app)
        let kept = Set(history.entries.map(\.id))
        thumbnails = thumbnails.filter { kept.contains($0.key) }
        return id
    }
}
