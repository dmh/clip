// `make preview`: takes the screenshots for the README. They show the real windows and the real menu of Clip
// with example entries. It never reads the real clipboard, and all texts and pictures in it are made up.
// Only in debug builds: the released Clip has no code that takes screenshots.

#if DEBUG

import AppKit
import ClipCore
@preconcurrency import ScreenCaptureKit
import SwiftUI

@MainActor
func writePreview(to folder: String) async throws {
    NSApp.setActivationPolicy(.accessory)
    NSApp.applicationIconImage = NSImage(contentsOfFile: "Resources/AppIcon.icns")
    for (name, look) in [("light", NSAppearance.Name.aqua), ("dark", .darkAqua)] {
        let screenshots = Screenshots(folder: folder, end: "-\(name).png", look: look)
        try await screenshots.save("history", exampleHistory())
        try await screenshots.save("favorites", exampleFavorites())
        try await screenshots.save("prompts", examplePicker())
        try await screenshots.saveEditor("prompts-editor")
        try await screenshots.save(
            "allow", PermissionView(app: nil, place: "~/Applications/Clip.app", close: {}))
        try await screenshots.save(
            "update",
            UpdateView.offer(
                "1.1.0", installed: "1.0.0", changes: releases(in: exampleChangelog, after: "1.0.0"),
                choices: [("Later", {}), ("Update", {})]))
        try await screenshots.saveMenu("menu")
    }
}

@MainActor
private struct Screenshots {
    let folder: String
    let end: String
    let look: NSAppearance.Name

    private struct Failure: Error {
        let message: String
    }

    func save(_ name: String, _ dialog: some View) async throws {
        let window = ExampleDialog(name)
        window.fill(with: dialog)
        try await save(name, window)
    }

    func save(_ name: String, _ history: HistoryModel) async throws {
        let content = HistoryView.host(history)
        let window = NSWindow(
            contentRect: content.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = content
        window.backgroundColor = .clear
        window.isOpaque = false
        window.hasShadow = true
        try await save(name, window)
    }

    func saveEditor(_ name: String) async throws {
        let window = ExampleEditor(
            PromptsStore(Prompts(examplePrompts), folder: .temporaryDirectory.appending(path: "clip-preview")))
        window.fill()
        try await save(name, window)
    }

    func saveMenu(_ name: String) async throws {
        let app = AppDelegate()
        nonisolated(unsafe) let menu = NSMenu()  // only used on the main thread
        app.fill(menu, reach: .someApps, readsClipboard: true)
        menu.appearance = NSAppearance(named: look)
        menu.items.first { $0.title == "Start at Login" }?.state = .on
        let bottom = place(for: menu.size)
        let top = CGPoint(x: bottom.x, y: bottom.y + menu.size.height)
        // From the run loop: an open menu blocks its caller, and this task must go on.
        RunLoop.main.perform {
            MainActor.assumeIsolated { _ = menu.popUp(positioning: nil, at: top, in: nil) }
        }
        defer { menu.cancelTracking() }
        try await Task.sleep(for: .seconds(1))
        // A menu is two windows. The larger one is the glass with the shadow, and it brings the other one.
        let glass = NSApp.windows.filter { $0.isVisible && $0.level == .popUpMenu }
            .max { $0.frame.width < $1.frame.width }
        guard let glass else { throw Failure(message: "no menu") }
        guard look == .aqua else { return try await save(name, number: glass.windowNumber) }
        // With nothing behind it, light glass is gray.
        let paper = NSWindow(
            contentRect: glass.frame, styleMask: .borderless, backing: .buffered, defer: false)
        paper.isReleasedWhenClosed = false
        paper.backgroundColor = .white
        paper.level = .popUpMenu
        paper.addChildWindow(glass, ordered: .above)
        paper.orderFrontRegardless()
        defer { paper.close() }
        try await Task.sleep(for: .seconds(0.5))
        try await save(name, number: paper.windowNumber)
    }

    /// Behind all other windows, so it disturbs nobody.
    private func save(_ name: String, _ window: NSWindow) async throws {
        window.appearance = NSAppearance(named: look)
        window.setFrameOrigin(place(for: window.frame.size))
        window.level = .normal
        window.orderBack(nil)
        defer { window.close() }
        try await Task.sleep(for: .seconds(0.5))
        try await save(name, number: window.windowNumber)
    }

    /// The lower left corner of a window in the middle of the sharpest display.
    private func place(for size: CGSize) -> CGPoint {
        let screen = NSScreen.screens.max { $0.backingScaleFactor < $1.backingScaleFactor }
        let area = screen?.visibleFrame ?? .zero
        return CGPoint(x: area.midX - size.width / 2, y: area.midY - size.height / 2)
    }

    /// macOS lets an app take screenshots of its own windows without a permission.
    private func save(_ name: String, number: Int) async throws {
        let content = try await SCShareableContent.currentProcess
        guard let window = content.windows.first(where: { $0.windowID == number }) else {
            throw Failure(message: "no window for \(name)")
        }
        let settings = SCScreenshotConfiguration()
        settings.showsCursor = false
        settings.ignoreShadows = false
        let image = try await SCScreenshotManager.captureScreenshot(
            contentFilter: SCContentFilter(desktopIndependentWindow: window), configuration: settings
        ).sdrImage
        let png = image.flatMap {
            NSBitmapImageRep(cgImage: $0).representation(using: .png, properties: [:])
        }
        guard let png else { throw Failure(message: "no picture for \(name)") }
        try png.write(to: URL(filePath: "\(folder)/\(name)\(end)"))
    }
}

/// Looks active without the keyboard: the blue button is only blue in an active window.
private final class ExampleDialog: SmallWindow {
    // AppKit asks this method. It is not public.
    @objc func hasKeyAppearance() -> Bool { true }
}

private final class ExampleEditor: PromptsWindow {
    @objc func hasKeyAppearance() -> Bool { true }
}

// MARK: Example entries

@MainActor
private struct Examples {
    private(set) var history = History(limits: Config.history)
    private(set) var thumbnails: [Entry.ID: CGImage] = [:]
    private var date: Date
    private let step: TimeInterval

    init(from date: Date, step: TimeInterval) {
        self.date = date
        self.step = step
    }

    mutating func add(_ text: String, _ app: String) {
        history.add(.text(text), date: date, app: app)
        date += step
    }

    mutating func add(_ image: CGImage?, _ app: String) {
        guard let image,
            let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]),
            let decoded = DecodedImage(data, isPNG: true)
        else { return }
        let id = history.add(
            .image(png: decoded.png, width: decoded.width, height: decoded.height), date: date,
            app: app)
        thumbnails[id] = decoded.thumbnail
        date += step
    }
}

/// A text and two screenshots are marked, to paste them at once.
@MainActor
private func exampleHistory() -> HistoryModel {
    let today = Calendar.current.startOfDay(for: .now)
    var examples = Examples(from: today + 14 * 3600, step: 180)
    examples.add("Thanks, looks good to me!", "Mail")
    examples.add("#6E8592", "Figma")
    examples.add("npm run build", "Terminal")
    examples.add("https://example.com/cabins/lake", "Safari")
    examples.add("git commit -m \"Give all cards the same height\"", "Terminal")
    examples.add(picture(of: ExampleChart()), "Numbers")
    examples.add("Here is the design, and how the page looks now. Please fix the cards.", "Notes")
    examples.add(picture(of: ExamplePage(isFinished: true)), "Figma")
    examples.add(picture(of: ExamplePage(isFinished: false)), "Safari")

    let model = HistoryModel()
    model.thumbnails = examples.thumbnails
    model.picker = Picker(history: examples.history.entries)
    model.picker.move(by: 6)
    model.picker.toggleFavorite()
    model.picker.move(by: -4)
    model.picker.toggleMark()
    model.picker.move(by: -1)
    model.picker.toggleMark()
    model.picker.move(by: -1)
    model.picker.toggleMark()
    model.picker.move(by: 1)
    return model
}

@MainActor
private func exampleFavorites() -> HistoryModel {
    let start = DateComponents(calendar: .current, year: 2026, month: 12, day: 7).date ?? .now
    var examples = Examples(from: start, step: 2 * 24 * 3600)
    examples.add("https://example.com/help/first-steps", "Safari")
    examples.add("Best regards,\nAnna Smith\nExample Inc.", "Mail")
    examples.add(
        NSImage(contentsOfFile: "docs/icon.png")?.cgImage(forProposedRect: nil, context: nil, hints: nil),
        "Preview")
    examples.add("npm run build", "Terminal")
    examples.add(
        """
        Review my last change.

        1. Look for bugs first.
        2. Then look for code that can be simpler.
        3. Check the texts that people see.

        Show me a list. Don't change anything yet.
        """, "Notes")

    let model = HistoryModel()
    model.thumbnails = examples.thumbnails
    model.picker = Picker(favorites: Favorites(entries: examples.history.entries))
    model.picker.show(.favorites)
    return model
}

@MainActor
private func examplePicker() -> HistoryModel {
    let model = HistoryModel()
    model.picker = Picker(prompts: Prompts(examplePrompts).entries)
    model.picker.show(.prompts)
    return model
}

private let examplePrompts = [
    Prompt(
        title: "Fix a failed test",
        text: """
            The first picture is the page. The second one is the test that fails.

            1. Find the cause. Don't change anything yet.
            2. Explain it in two sentences.
            3. Fix it, and run all tests again.

            Don't change the test.
            """),
    Prompt(title: "Review my last change", text: "Review my last change."),
    Prompt(title: "Explain this error", text: "Explain this error in simple words."),
    Prompt(title: "Make a plan, no code yet", text: "Make a plan first."),
    Prompt(title: "Write the missing tests", text: "Write the missing tests."),
    Prompt(title: "Write a commit message", text: "Write a commit message."),
]

private let exampleChangelog = """
    ## 1.1.0 (2026-12-28)

    ### New

    - **Favorites:** press S to keep a text or an image, also after a restart.
    - **About Clip** in the menu shows your version, with a link to all changes.

    ### Changed

    - The shortcuts that move windows are off until you turn them on in the menu.

    ### Fixed

    - Several images that you paste at once keep their order.
    """

#endif
