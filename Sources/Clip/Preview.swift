// `make preview`: draws the history window with example entries, for the README. It never reads the
// real clipboard. All example texts and screenshots are made up here.

import AppKit
import ClipCore

@MainActor
func writePreview(to folder: String) -> Bool {
    var history = History(limits: Config.history)
    var thumbnails: [Entry.ID: CGImage] = [:]
    let start = Calendar.current.startOfDay(for: .now).addingTimeInterval(14 * 3600)
    func date() -> Date { start.addingTimeInterval(Double(history.entries.count) * 180) }
    func add(_ text: String, _ app: String) { history.add(.text(text), date: date(), app: app) }
    func add(_ image: CGImage?, _ app: String) {
        guard let image,
            let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]),
            let decoded = DecodedImage(data, isPNG: true)
        else { return }
        let id = history.add(
            .image(png: decoded.png, width: decoded.width, height: decoded.height),
            date: date(), app: app)
        thumbnails[id] = decoded.thumbnail
    }

    add("Thanks, looks good to me!", "Mail")
    add("#2F6FDE", "Figma")
    add("npm run build", "Terminal")
    add("https://developer.apple.com/documentation/appkit/nspanel", "Safari")
    add("SELECT id, total FROM orders WHERE discount > 0", "Code")
    add(exampleChart(), "Safari")
    add("The sign-up form shows the wrong error. Can you find out why?", "Notes")
    add(exampleForm(), "Safari")
    add(exampleTerminal(), "Terminal")

    let model = HistoryModel()
    model.thumbnails = thumbnails
    model.picker = Picker(history: history.entries)
    model.picker.move(by: 6)
    model.picker.toggleFavorite()
    model.picker.move(by: -6)
    model.picker.mark()
    model.picker.move(by: 2)
    model.picker.mark()
    model.picker.move(by: -1)
    model.picker.mark()
    return save(model, "\(folder)/history-dark.png", .darkAqua)
        && save(model, "\(folder)/history-light.png", .aqua)
}

@MainActor
private func save(_ model: HistoryModel, _ path: String, _ look: NSAppearance.Name) -> Bool {
    let view = HistoryView.host(model)
    let window = NSWindow(
        contentRect: view.frame, styleMask: .borderless, backing: .buffered, defer: false)
    window.appearance = NSAppearance(named: look)
    window.backgroundColor = .clear
    window.contentView = view
    view.layoutSubtreeIfNeeded()
    RunLoop.main.run(until: .now + 0.2)
    guard let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return false }
    view.cacheDisplay(in: view.bounds, to: bitmap)
    guard let png = bitmap.representation(using: .png, properties: [:]) else { return false }
    return (try? png.write(to: URL(filePath: path))) != nil
}

// MARK: Example screenshots, drawn from the top left

private func draw(_ width: Int, _ height: Int, _ content: () -> Void) -> CGImage? {
    guard
        let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    else { return nil }
    context.translateBy(x: 0, y: CGFloat(height))
    context.scaleBy(x: 1, y: -1)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: true)
    content()
    NSGraphicsContext.restoreGraphicsState()
    return context.makeImage()
}

private func color(_ hex: Int) -> NSColor {
    NSColor(
        srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255,
        blue: CGFloat(hex & 255) / 255, alpha: 1)
}

private func box(
    _ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ fill: Int,
    radius: CGFloat = 0, border: Int? = nil
) {
    let path = NSBezierPath(
        roundedRect: CGRect(x: x, y: y, width: width, height: height), xRadius: radius,
        yRadius: radius)
    color(fill).setFill()
    path.fill()
    if let border {
        color(border).setStroke()
        path.lineWidth = 3
        path.stroke()
    }
}

private func write(
    _ text: String, _ x: CGFloat, _ y: CGFloat, _ hex: Int, size: CGFloat = 26, bold: Bool = false,
    mono: Bool = false
) {
    let weight: NSFont.Weight = bold ? .semibold : .regular
    let font =
        mono
        ? NSFont.monospacedSystemFont(ofSize: size, weight: weight)
        : NSFont.systemFont(ofSize: size, weight: weight)
    text.draw(
        at: CGPoint(x: x, y: y), withAttributes: [.font: font, .foregroundColor: color(hex)])
}

private func exampleForm() -> CGImage? {
    draw(1120, 760) {
        box(0, 0, 1120, 760, 0xF3F5F8)
        box(260, 60, 600, 640, 0xFFFFFF, radius: 24)
        write("Create your account", 320, 112, 0x1D222C, size: 40, bold: true)
        write("Email", 320, 200, 0x4A5363)
        box(320, 240, 480, 68, 0xFFFFFF, radius: 12, border: 0xD1453B)
        write("anna@example.com", 344, 257, 0x1D222C, size: 28)
        write("Enter a valid phone number", 320, 322, 0xD1453B, size: 24)
        write("Password", 320, 384, 0x4A5363)
        box(320, 424, 480, 68, 0xFFFFFF, radius: 12, border: 0xC3CBD6)
        write("••••••••••", 344, 441, 0x1D222C, size: 28)
        box(320, 548, 480, 76, 0x2F6FDE, radius: 14)
        write("Sign up", 510, 568, 0xFFFFFF, size: 30, bold: true)
    }
}

private func exampleTerminal() -> CGImage? {
    draw(1240, 560) {
        box(0, 0, 1240, 560, 0x14181F)
        let lines: [(String, Int)] = [
            ("$ npm test", 0xE8EAED), ("", 0),
            ("  signup.test.ts", 0xE8EAED),
            ("  ✓ creates an account", 0x7FD1A0),
            ("  ✗ shows the email error", 0xFF7B6B), ("", 0),
            ("  Expected: \"This email is already in use\"", 0x7FD1A0),
            ("  Received: \"Enter a valid phone number\"", 0xFF7B6B), ("", 0),
            ("  1 failed, 1 passed", 0xE8EAED),
        ]
        for (index, line) in lines.enumerated() {
            write(line.0, 44, 40 + CGFloat(index) * 48, line.1, size: 32, mono: true)
        }
    }
}

private func exampleChart() -> CGImage? {
    draw(1200, 700) {
        box(0, 0, 1200, 700, 0xFFFFFF)
        write("New accounts per week", 60, 44, 0x1D222C, size: 38, bold: true)
        for (index, height) in [210, 260, 240, 330, 390, 370, 460].enumerated() {
            box(
                70 + CGFloat(index) * 154, 640 - CGFloat(height), 110, CGFloat(height),
                index == 6 ? 0x2F6FDE : 0xB9CDF4, radius: 10)
        }
    }
}
