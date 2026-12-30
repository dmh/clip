// The permission to control other apps, and the window that asks for it.
// Since macOS 27.3 the user can allow it for single apps, which is all Clip needs. But macOS shows no
// permission message for an app without Apple's assistive entitlement, and doesn't add it to the list in
// System Settings. Only the + button there does, so Clip asks itself.
// macOS has one setting for all of Clip. To paste only in chosen apps but move the windows of all apps, Clip
// would need a second app, and the author decided against that for now.

import AppKit
import SwiftUI

@MainActor
enum Permission {
    /// The apps that Clip may control.
    enum Reach {
        case noApp, someApps, everyApp
    }

    private static let window = PermissionWindow()

    // Looked up by name, so Clip also builds with Command Line Tools older than 27.3.
    private static let target = constant("kAXTrustedCheckOptionTargetBundleIdentifier")
    private static let everyApp = constant("kAXTrustedCheckTargetAllApplications")

    static var controlsSomeApp: Bool { AXIsProcessTrusted() }

    static var reach: Reach { controls(nil) ? .everyApp : controlsSomeApp ? .someApps : .noApp }

    static var clipboard: Bool {
        let access = NSPasteboard.general.accessBehavior
        return access != .ask && access != .alwaysDeny
    }

    /// Whether Clip may paste into this app and move its windows. Without an app: every app.
    static func controls(_ app: NSRunningApplication?) -> Bool {
        // Clip's own windows need no permission, but macOS answers false for them.
        if app == .current { return true }
        // Left as is: single apps are allowed by their ID, so an app without one needs "every app".
        guard let target, let name = app?.bundleIdentifier ?? everyApp else { return controlsSomeApp }
        return AXIsProcessTrustedWithOptions([target: name] as CFDictionary)
    }

    /// Asks the user to allow this app, or without an app, the ones they want.
    static func request(for app: NSRunningApplication? = nil) {
        if target != nil {
            window.show(for: app)
        } else {
            // The value of `kAXTrustedCheckOptionPrompt`, which Swift 6 rejects as a global variable.
            AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
        }
    }

    static func openSettings(_ page: String) {
        let address = "x-apple.systempreferences:com.apple.preference.security?\(page)"
        if let url = URL(string: address) { NSWorkspace.shared.open(url) }
    }

    private static func constant(_ name: String) -> String? {
        let everyLibrary = UnsafeMutableRawPointer(bitPattern: -2)  // RTLD_DEFAULT
        return dlsym(everyLibrary, name).map { $0.load(as: CFString.self) as String }
    }
}

/// Shows the steps in the top right corner, next to System Settings. Closes by itself when the user has allowed
/// the app it asks for, or their first app. When they add more apps, only they know when they are done.
@MainActor
final class PermissionWindow {
    private let window = SmallWindow("Allow \(AppInfo.name)", inCorner: true)
    private var check: Task<Void, Never>?

    func show(for app: NSRunningApplication?) {
        window.show(PermissionView(app: app?.localizedName, close: window.close))

        let hadSomeApp = Permission.controlsSomeApp
        check?.cancel()
        check = Task { [window] in
            while window.isVisible, !Task.isCancelled {
                let isDone =
                    Permission.controls(app)
                    || app == nil && !hadSomeApp && Permission.controlsSomeApp
                if isDone { return window.close() }
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }
}

struct PermissionView: View {
    /// The name of the app to allow.
    let app: String?
    var place = NSString(string: Bundle.main.bundlePath).abbreviatingWithTildeInPath
    let close: () -> Void
    private let clip = AppInfo.name
    private let action = WindowShortcuts.isOn ? "paste and move windows" : "paste"

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Allow \(clip) to \(action) in \(app ?? "other apps")").font(.headline)
            Text("You choose the apps in System Settings:")
            VStack(alignment: .leading, spacing: 8) {
                step(1, "Click **Open Settings** below.")
                step(2, "Click **+** under the list and choose \(clip):\n\(place)")
                step(3, "Click **Choose Apps** and add \(app ?? "the apps you want").")
                step(4, "Set each app to **Always**. Clip doesn't work with **Ask First**.")
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("Clip doesn't need **Override System Protections**.")
                Text("If \(clip) is in the list but doesn't work, remove it with **−** and add it again.")
            }
            .foregroundStyle(.secondary)
            DialogButtons(choices: [
                ("Close", close),
                ("Open Settings", { Permission.openSettings("Privacy_Accessibility") }),
            ])
        }
        .font(.system(size: 13))
        .fixedSize(horizontal: false, vertical: true)
        // Not wider: on a small display, only 350 points are free next to System Settings.
        .frame(width: 300)
        .padding(20)
    }

    private func step(_ number: Int, _ text: LocalizedStringKey) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text("\(number).").monospacedDigit().foregroundStyle(.secondary)
            Text(text)
        }
    }
}
