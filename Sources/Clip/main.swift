import AppKit

let app = NSApplication.shared

#if DEBUG
let arguments = CommandLine.arguments
if let index = arguments.firstIndex(of: "--preview"), index + 1 < arguments.count {
    Task {
        do {
            try await writePreview(to: arguments[index + 1])
            exit(0)
        } catch {
            print("Error: \(error)")
            exit(1)
        }
    }
    app.run()
}
#endif

let delegate = AppDelegate()
app.delegate = delegate
app.run()
