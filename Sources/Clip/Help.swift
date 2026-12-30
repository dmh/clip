// The "How Clip Works" window. The shortcuts and limits in it come from `Config`; the keys of the open
// history are in `HistoryPanel.handle` and must be changed here too.

import ClipCore
import SwiftUI

struct HelpView: View {
    let windowShortcutsOn: Bool
    let close: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            section("Paste from the history") {
                HStack(spacing: 6) {
                    Text("Hold")
                    Keys(names: Config.historyShortcut.names.dropLast())
                    Text("and press")
                    Keys(names: Config.historyShortcut.names.suffix(1))
                }
                Text("Keep the first two keys down while you choose. Release them to paste.")
                table([
                    (["V", "↓"], "Next row"),
                    (["↑"], "Previous row"),
                    (["←", "→"], "Show the history, the favorites or the prompts"),
                    ([Config.markKey.name], "Mark the row to paste several at once, or remove the mark"),
                    ([Config.favoriteKey.name], "Add the row to the favorites, or remove it"),
                    ([Config.topKey.name], "In the favorites: move the row to the top"),
                    ([Config.editorKey.name], "Edit the prompt, or make one from a text in the history"),
                    (["C"], "Close without pasting"),
                ])
                Text("The yellow numbers show the paste order: the first row you mark comes first.")
            }
            section("Good to know") {
                Text(
                    """
                    Clip keeps the last \(Config.history.texts) texts and \(Config.history.images) \
                    images. They are gone when Clip quits.
                    """)
                Text(
                    """
                    Favorites and prompts stay. Clip saves them on this Mac without encryption, so \
                    don't add passwords.
                    """)
                Text(
                    """
                    Some password managers don't mark passwords as secret. Choose "Pause History" \
                    in the Clip menu before you copy one.
                    """)
                if !AppInfo.isDev {
                    Text("Clip connects to the internet only when you choose \"Check for Updates…\".")
                }
            }
            section("Move windows") {
                if windowShortcutsOn {
                    table(Config.windowShortcuts.map { ($0.0.names, $0.1.title) })
                } else {
                    Text("Turned off. Choose \"Window Shortcuts\" in the Clip menu to turn it on.")
                }
            }
            DialogButtons(choices: [("OK", close)])
        }
        .font(.system(size: 13))
        .padding(24)
        .frame(width: 520, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.system(size: 17, weight: .semibold))
            content()
        }
    }

    private func table(_ rows: [([String], String)]) -> some View {
        Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 16, verticalSpacing: 8) {
            ForEach(rows.indices, id: \.self) { index in
                GridRow {
                    Keys(names: rows[index].0)
                    Text(rows[index].1)
                }
            }
        }
    }
}

private struct Keys: View {
    let names: [String]

    init(names: some Sequence<String>) {
        self.names = Array(names)
    }

    var body: some View {
        HStack(spacing: 4) {
            ForEach(names, id: \.self) { name in
                Text(name)
                    .font(.system(size: 12, weight: .medium))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .frame(minWidth: 24)
                    .background(.quaternary, in: RoundedRectangle(cornerRadius: 5))
            }
        }
    }
}

extension WindowAction {
    fileprivate var title: String {
        switch self {
        case .maximize: "Maximize"
        case .centerTwoThirds: "Center two thirds"
        case .previousDisplay: "Move to the previous display"
        case .nextDisplay: "Move to the next display"
        }
    }
}
