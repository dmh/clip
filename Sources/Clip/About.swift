// "About Clip": the version and the links of the project.

import AppKit
import SwiftUI

struct AboutView: View {
    let close: () -> Void
    private let project = AppInfo.project
    private let copyright =
        Bundle.main.object(forInfoDictionaryKey: "NSHumanReadableCopyright") as? String

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 14) {
                Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 56, height: 56)
                VStack(alignment: .leading, spacing: 6) {
                    Text("\(AppInfo.name) \(AppInfo.version)").font(.headline)
                    Group {
                        Text("Clipboard history for macOS. What you copy stays on your Mac.")
                        if let copyright { Text(copyright) }
                    }
                    .foregroundStyle(.secondary)
                    HStack(spacing: 16) {
                        Link("Changelog", destination: project.appending(path: "blob/main/CHANGELOG.md"))
                        Link("Source Code", destination: project)
                        Link("Report a Problem", destination: project.appending(path: "issues"))
                    }
                    // The window stays above other apps, so it would cover the page in the browser.
                    .environment(\.openURL, OpenURLAction { _ in
                        close()
                        return .systemAction
                    })
                }
                .padding(.top, 6)
            }
            DialogButtons(choices: [("OK", close)])
        }
        .font(.system(size: 13))
        .fixedSize()
        .padding(20)
    }
}
