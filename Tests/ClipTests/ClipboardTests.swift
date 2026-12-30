import AppKit
import ClipCore
import Testing

@testable import Clip

// Each test uses its own pasteboard, never the real clipboard.
@MainActor
private func withPasteboard(_ test: (NSPasteboard) async throws -> Void) async rethrows {
    let pasteboard = NSPasteboard.withUniqueName()
    try await test(pasteboard)
    pasteboard.releaseGlobally()
}

private func bitmap(width: Int, height: Int) throws -> NSBitmapImageRep {
    try #require(
        NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8,
            samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
            bytesPerRow: 0, bitsPerPixel: 0))
}

@MainActor
private func waitForEntries(_ count: Int, in clipboard: Clipboard) async throws {
    for _ in 0..<100 where clipboard.history.entries.count < count {
        try await Task.sleep(for: .milliseconds(20))
    }
}

@MainActor
@Test func aTextIsSavedOnceAndAPasswordNever() async {
    await withPasteboard { pasteboard in
        let clipboard = Clipboard(pasteboard)
        pasteboard.clearContents()
        pasteboard.setString("hello", forType: .string)
        clipboard.check()
        clipboard.check()
        #expect(clipboard.history.entries.map(\.content) == [.text("hello")])

        pasteboard.clearContents()
        pasteboard.setString("example password", forType: .string)
        pasteboard.setString("", forType: .init("org.nspasteboard.ConcealedType"))
        clipboard.check()
        #expect(clipboard.history.entries.count == 1)
    }
}

@MainActor
@Test func copiesDuringAPauseAreNotSavedLater() async {
    await withPasteboard { pasteboard in
        let clipboard = Clipboard(pasteboard)
        clipboard.paused = true
        pasteboard.clearContents()
        pasteboard.setString("hidden", forType: .string)
        clipboard.check()
        clipboard.paused = false
        clipboard.check()
        #expect(clipboard.history.entries.isEmpty)
    }
}

@MainActor
@Test func aTIFFImageBecomesAPNGWithAThumbnail() async throws {
    try await withPasteboard { pasteboard in
        let clipboard = Clipboard(pasteboard)
        pasteboard.clearContents()
        pasteboard.setData(try bitmap(width: 640, height: 400).tiffRepresentation, forType: .tiff)
        clipboard.check()
        try await waitForEntries(1, in: clipboard)
        let entry = try #require(clipboard.history.entries.first)
        guard case .image(let png, 640, 400) = entry.content else {
            Issue.record("not an image of 640 × 400")
            return
        }
        #expect(png.starts(with: [0x89, 0x50, 0x4E, 0x47]))
        #expect(clipboard.thumbnails[entry.id]?.width == 200)
    }
}

@MainActor
@Test func severalImagesArePutBackAsFilesInOrder() async throws {
    try await withPasteboard { pasteboard in
        let clipboard = Clipboard(pasteboard)
        for width in [30, 40, 50] {
            pasteboard.clearContents()
            let png = try bitmap(width: width, height: 20).representation(using: .png, properties: [:])
            pasteboard.setData(png, forType: .png)
            clipboard.check()
            try await waitForEntries(width / 10 - 2, in: clipboard)
        }
        clipboard.put(.images(clipboard.history.entries.reversed()))
        let files = pasteboard.readObjects(forClasses: [NSURL.self]) as? [URL] ?? []
        let widths = files.map { NSBitmapImageRep(data: (try? Data(contentsOf: $0)) ?? Data())?.pixelsWide }
        #expect(widths == [30, 40, 50])
        clipboard.check()
        #expect(clipboard.history.entries.count == 3)
    }
}

@MainActor
private final class PasteCounter: NSTextView {
    var count = 0
    override func paste(_ sender: Any?) { count += 1 }
}

@MainActor
@Test func aWindowOfClipGetsThePasteWithoutAKey() {
    let window = NSWindow(contentRect: .zero, styleMask: .borderless, backing: .buffered, defer: true)
    window.isReleasedWhenClosed = false
    let text = PasteCounter(frame: .zero)
    window.contentView = text
    window.makeFirstResponder(text)
    Clipboard.pressPaste(in: window)
    #expect(text.count == 1)
}
