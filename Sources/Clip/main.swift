import AppKit

let app = NSApplication.shared

let arguments = CommandLine.arguments
if let index = arguments.firstIndex(of: "--preview"), index + 1 < arguments.count {
    exit(writePreview(to: arguments[index + 1]) ? 0 : 1)
}

let delegate = AppDelegate()
app.delegate = delegate
app.run()
