// Which Clip this is: the released one, or Clip Dev from `make dev`. Both are the same program; only
// Info.plist and the icon differ. `OtherClip` makes sure that only one of them runs.

import AppKit

enum AppInfo {
    static let releasedID = "io.github.dmh.clip"
    static let devID = "\(releasedID).dev"

    /// Also names the folder of the favorites and prompts, the temporary files and the log, so the two never share
    /// them.
    static let id = Bundle.main.bundleIdentifier ?? releasedID
    static let isDev = id == devID
    static let name = isDev ? "Clip Dev" : "Clip"
    static let version =
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    static let project = URL(string: "https://github.com/dmh/clip")!
}

@MainActor
enum OtherClip {
    /// Waits until it is gone, because macOS gives a shortcut to only one of them (see `HotKeys.add`).
    static func quit() {
        let others = [AppInfo.releasedID, AppInfo.devID]
            .flatMap { NSRunningApplication.runningApplications(withBundleIdentifier: $0) }
            .filter { $0 != .current }
        for app in others {
            log.notice("asks \(app.bundleIdentifier ?? "", privacy: .public) to quit")
            app.terminate()
        }
        for app in others where !isGone(app, within: 2) {
            app.forceTerminate()
            _ = isGone(app, within: 1)
        }
    }

    /// `isTerminated` changes only while the run loop runs, so this asks the system.
    private static func isGone(_ app: NSRunningApplication, within seconds: TimeInterval) -> Bool {
        let end = Date.now + seconds
        while kill(app.processIdentifier, 0) == 0 {
            if Date.now > end { return false }
            usleep(20_000)
        }
        return true
    }
}
