// The prompts editor: the list on the left, the selected prompt on the right. `open` shows it.
// There is no "Save" button, because `PromptsStore` saves each change. Esc closes the window: AppKit does that for
// a panel, from the text fields and the list too.

import AppKit
import ClipCore
import SwiftUI

/// Takes the keyboard while the app in front stays in front, like the history window: `NSApp.activate()` isn't
/// reliable after a shortcut. And when this window closes, the user is back in that app.
class PromptsWindow: NSPanel {
    /// Off only while the history closes, see `HistoryPanel.close`.
    var takesKeyboard = true
    private let store: PromptsStore

    init(_ store: PromptsStore) {
        self.store = store
        super.init(
            contentRect: CGRect(x: 0, y: 0, width: 820, height: 500),
            styleMask: [.titled, .closable, .resizable, .fullSizeContentView, .nonactivatingPanel],
            backing: .buffered, defer: true)
        title = "Prompts Editor"
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        // Above other apps and on every desktop: Clip has no Dock icon, so nobody could find a hidden window again.
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
    }

    /// The row is from the history window, see `Prompts.open`.
    func open(_ row: Entry? = nil) {
        store.change { $0.open(row) }
        show()
    }

    private func add() {
        store.change { $0.add() }
        show()
    }

    private func show() {
        fill()
        if frameAutosaveName.isEmpty {
            center()
            setFrameAutosaveName("Prompts")
        }
        orderFrontRegardless()
        makeKey()
    }

    /// A new view each time, because it puts the cursor in its text or in its title.
    func fill() {
        let content = NSHostingView(
            rootView: PromptsView(store: store, add: { [weak self] in self?.add() }))
        content.sceneBridgingOptions = [.toolbars]
        content.sizingOptions = [.minSize]  // the user chooses the size
        contentView = content
    }

    override var canBecomeKey: Bool { takesKeyboard }

    /// Gets each paste that no text field takes, so when the list has the keyboard. It goes into the shown prompt.
    @objc func paste(_ sender: Any?) {
        guard let text = contentView?.textView, makeFirstResponder(text) else { return }
        text.paste(sender)
    }

    override func close() {
        super.close()
        store.change { $0.removeEmpty() }
    }
}

extension NSView {
    fileprivate var textView: NSTextView? {
        self as? NSTextView ?? subviews.lazy.compactMap(\.textView).first
    }
}

private struct PromptsView: View {
    private enum Field {
        case title, text
    }

    let store: PromptsStore
    let add: () -> Void
    @FocusState private var focus: Field?
    @Environment(\.undoManager) private var undo
    @Environment(\.appearsActive) private var hasKeyboard

    var body: some View {
        NavigationSplitView {
            list
                .toolbar(removing: .sidebarToggle)
                .navigationSplitViewColumnWidth(min: 180, ideal: 240, max: 400)
        } detail: {
            Group {
                if let prompt = store.prompts.current {
                    // Each prompt has its own text fields, so Cmd+Z never brings back the text of another one.
                    editor(prompt).id(prompt.id)
                } else {
                    ContentUnavailableView {
                        Text("No Prompts")
                    } actions: {
                        Button("New Prompt", action: add)
                    }
                }
            }
            .toolbar {
                ToolbarSpacer(.flexible)
                ToolbarItemGroup {
                    Button("Delete", systemImage: "trash", action: remove)
                        .disabled(store.prompts.selected == nil)
                        .help("Delete this prompt. ⌘Z brings it back.")
                    Button("New Prompt", systemImage: "square.and.pencil", action: add)
                        .keyboardShortcut("n")
                        .help("New prompt (⌘N)")
                }
            }
        }
        .frame(minWidth: 560, minHeight: 320)
        .task { focus = store.prompts.current?.title.isEmpty == false ? .text : .title }
    }

    private var list: some View {
        List(
            selection: Binding(
                get: { store.prompts.selected }, set: { id in store.change { $0.select(id) } })
        ) {
            ForEach(store.prompts.all) { prompt in
                Text(prompt.name ?? "New Prompt").lineLimit(1)
            }
            .onMove { rows, gap in
                guard let row = rows.first else { return }
                store.change { $0.move(from: row, to: gap) }
            }
        }
        .onDeleteCommand(perform: remove)
    }

    private func editor(_ prompt: Prompt) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            TextField(
                "Title",
                text: Binding(
                    get: { prompt.title }, set: { new in store.change { $0[prompt.id]?.title = new } })
            )
            .textFieldStyle(.plain)
            .font(.system(size: 20, weight: .semibold))
            .focused($focus, equals: .title)
            .onSubmit { focus = .text }
            .padding(.horizontal, TextArea.margin.width)
            TextArea(start: prompt.text) { new in store.change { $0[prompt.id]?.text = new } }
                .focused($focus, equals: .text)
                .overlay(alignment: .topLeading) {
                    if prompt.text.isEmpty {
                        Text("Write the prompt here")
                            .font(Font(TextArea.font))
                            .foregroundStyle(.tertiary)
                            .padding(.leading, TextArea.margin.width)
                            .padding(.top, TextArea.margin.height)
                            .allowsHitTesting(false)
                    }
                }
            VStack(alignment: .leading, spacing: 10) {
                Divider()
                Text("Press Esc to save and close").font(.system(size: 12)).foregroundStyle(.secondary)
            }
            .padding(.horizontal, TextArea.margin.width)
            .opacity(hasKeyboard ? 1 : 0)  // without the keyboard, Esc would go to another app
        }
        .padding(.top, 6)
        .padding(.bottom, 14)
    }

    private func remove() {
        store.removeSelected(undo)
    }
}

/// Not SwiftUI's own `TextEditor`: it turns -- into a dash, and it doesn't report what Cmd+Z changes, so the text from
/// before would stay saved.
private struct TextArea: NSViewRepresentable {
    static let font = NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)
    static let margin = CGSize(width: 24, height: 8)

    let start: String
    let onChange: (String) -> Void

    func makeCoordinator() -> Listener { Listener() }

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSTextView.scrollableTextView()
        guard let view = scroll.documentView as? NSTextView else { return scroll }
        scroll.drawsBackground = false
        view.drawsBackground = false
        view.isRichText = false
        view.allowsUndo = true
        view.isAutomaticQuoteSubstitutionEnabled = false
        view.isAutomaticDashSubstitutionEnabled = false
        view.isAutomaticSpellingCorrectionEnabled = false
        view.textContainerInset = Self.margin
        view.textContainer?.lineFragmentPadding = 0
        let lines = NSMutableParagraphStyle()
        lines.lineSpacing = 3
        view.defaultParagraphStyle = lines
        view.typingAttributes = [
            .font: Self.font, .foregroundColor: NSColor.textColor, .paragraphStyle: lines,
        ]
        view.string = start
        view.setSelectedRange(NSRange(location: 0, length: 0))
        view.setAccessibilityLabel("Prompt")
        view.textStorage?.delegate = context.coordinator
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        context.coordinator.onChange = onChange
    }

    /// Not the delegate of the text view: macOS 27 doesn't tell it about a change by Cmd+Z.
    final class Listener: NSObject, NSTextStorageDelegate {
        var onChange: (String) -> Void = { _ in }

        func textStorage(
            _ text: NSTextStorage, didProcessEditing change: NSTextStorageEditActions,
            range: NSRange, changeInLength: Int
        ) {
            if change.contains(.editedCharacters) { onChange(text.string) }
        }
    }
}
