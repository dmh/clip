// "Check for Updates…": asks GitHub for the newest version and shows the answer in a small window.
// `install.sh` does the update. It is the script that people install Clip with, and a copy is in the app:
// it downloads the new version, checks its signature, puts it in place, quits this one and starts it.

import AppKit
import ClipCore
import SwiftUI

@MainActor
final class Updater {
    /// GitHub sends this address on to the page of the newest release.
    private static let newest = URL(string: "https://github.com/dmh/clip/releases/latest")!
    private static let oldVersion = "updatingFrom"

    private let window = SmallWindow()
    private var search: Task<Void, Never>?
    private var isUpdating = false

    func check() {
        guard !isUpdating else { return show("Updating Clip…", isBusy: true) }
        show("Looking for a new version…", isBusy: true)
        search?.cancel()
        search = Task {
            do {
                let page = try await Self.newestPage()
                guard !Task.isCancelled, window.isVisible else { return }
                guard let version = releaseVersion(in: page) else {
                    throw Failure(errorDescription: "GitHub shows no release of Clip. Try again later.")
                }
                log.notice("newest version: \(version, privacy: .public)")
                if isNewer(version, than: AppInfo.version) {
                    offer(version, page)
                } else {
                    show("Clip is up to date", "You have version \(AppInfo.version).", [ok])
                }
            } catch {
                guard !Task.isCancelled, window.isVisible else { return }
                show("Clip can't look for a new version", error.localizedDescription, [ok])
            }
        }
    }

    /// Call it at every start: after an update, the new version says that it worked.
    func finish() {
        let old = UserDefaults.standard.string(forKey: Self.oldVersion)
        UserDefaults.standard.removeObject(forKey: Self.oldVersion)
        guard let old, old != AppInfo.version else { return }
        show("Clip is updated", "You have version \(AppInfo.version) now.", [ok])
    }

    private func offer(_ version: String, _ page: URL) {
        show(
            "Clip \(version) is available",
            """
            You have version \(AppInfo.version). Clip quits for a moment to update. After that, the history \
            is empty. Your favorites stay.
            """,
            [
                ("What's New", { NSWorkspace.shared.open(page) }),
                ("Later", { [window] in window.close() }),
                ("Update", { [weak self] in self?.update() }),
            ])
    }

    private func update() {
        guard !isUpdating, let script = Bundle.main.url(forResource: "install", withExtension: "sh")
        else { return }
        isUpdating = true
        show("Updating Clip…", isBusy: true)
        UserDefaults.standard.set(AppInfo.version, forKey: Self.oldVersion)
        Task {
            do {
                try await Self.run(script)
            } catch {
                UserDefaults.standard.removeObject(forKey: Self.oldVersion)
                log.error("not updated: \(error.localizedDescription, privacy: .public)")
                show("Clip isn't updated", error.localizedDescription, [ok])
            }
            isUpdating = false
        }
    }

    private static func newestPage() async throws -> URL {
        // Long enough to answer a firewall that asks about the connection first.
        var request = URLRequest(url: newest, timeoutInterval: 30)
        request.httpMethod = "HEAD"
        // Ephemeral: GitHub's cookies are not kept.
        let (_, response) = try await URLSession(configuration: .ephemeral).data(for: request)
        return response.url ?? newest
    }

    /// When the script fails, its last line says why. When it works, it quits this app before it ends.
    static func run(_ script: URL) async throws {
        let output = FileManager.default.temporaryDirectory.appending(path: "\(AppInfo.id).update.txt")
        try Data().write(to: output)
        let process = Process()
        process.executableURL = URL(filePath: "/bin/sh")
        process.arguments = [script.path]
        // A file, not a pipe: a pipe breaks when this app quits, and that would stop the script halfway.
        process.standardOutput = try FileHandle(forWritingTo: output)
        process.standardError = process.standardOutput
        let status = try await withCheckedThrowingContinuation {
            (done: CheckedContinuation<Int32, any Error>) in
            process.terminationHandler = { done.resume(returning: $0.terminationStatus) }
            do { try process.run() } catch { done.resume(throwing: error) }
        }
        guard status != 0 else { return }
        let lines = try String(contentsOf: output, encoding: .utf8).split(separator: "\n")
        throw Failure(errorDescription: lines.last.map(String.init))
    }

    private struct Failure: LocalizedError {
        let errorDescription: String?
    }

    // MARK: The window

    private typealias Choice = (title: String, action: () -> Void)

    private var ok: Choice { ("OK", { [window] in window.close() }) }

    /// The last choice is the one for Return.
    private func show(
        _ title: String, _ text: String? = nil, _ choices: [Choice] = [], isBusy: Bool = false
    ) {
        window.show(
            "Clip Update", level: .floating,
            UpdateView(title: title, text: text, isBusy: isBusy, choices: choices))
    }
}

struct UpdateView: View {
    let title: String
    let text: String?
    let isBusy: Bool
    let choices: [(title: String, action: () -> Void)]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 14) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 56, height: 56)
                VStack(alignment: .leading, spacing: 6) {
                    Text(title).font(.headline)
                    if let text { Text(text).foregroundStyle(.secondary) }
                    if isBusy { ProgressView().controlSize(.small) }
                }
                .padding(.top, 6)
            }
            if !choices.isEmpty {
                HStack {
                    Spacer()
                    ForEach(choices.indices, id: \.self) { index in
                        let button = Button(choices[index].title, action: choices[index].action)
                        if index == choices.count - 1 {
                            button.keyboardShortcut(.defaultAction)
                        } else {
                            button
                        }
                    }
                }
            }
        }
        .font(.system(size: 13))
        .fixedSize(horizontal: false, vertical: true)
        .frame(width: 380, alignment: .leading)
        .padding(20)
    }
}
