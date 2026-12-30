// `Prompt`: a text that the user writes in Clip, with a title. The history window shows it as an `Entry`.
// `Prompts`: all of them in the user's order, and the one that is open in the editor. `PromptsStore` saves them.

import Foundation

public struct Prompt: Identifiable, Equatable, Codable, Sendable {
    public let id: UUID
    public var title: String
    public var text: String

    public init(title: String = "", text: String = "") {
        id = UUID()
        self.title = title
        self.text = text
    }

    public var name: String? { firstLine(of: title) ?? firstLine(of: text) }

    fileprivate var isEmpty: Bool { title.isBlank && text.isBlank }
}

public struct Prompts: Equatable, Sendable {
    public private(set) var all: [Prompt]
    /// Nil only when there are no prompts.
    public private(set) var selected: Prompt.ID?

    public init(_ all: [Prompt] = []) {
        self.all = all
        selected = all.first?.id
    }

    public var current: Prompt? { selected.flatMap { self[$0] } }

    /// Without a new one that has no title and no text yet.
    public var written: [Prompt] { all.filter { !$0.isEmpty } }

    public var entries: [Entry] {
        all.filter { !$0.text.isBlank }.map {
            Entry(id: $0.id, content: .text($0.text), date: nil, app: nil, title: $0.name)
        }
    }

    /// A change of a prompt that is gone does nothing: the editor can send its last one after the removal.
    public subscript(id: Prompt.ID) -> Prompt? {
        get { all.first { $0.id == id } }
        set {
            guard let newValue, let index = all.firstIndex(where: { $0.id == id }) else { return }
            all[index] = newValue
        }
    }

    /// Nil changes nothing: the list sends it when the user clicks below the last row.
    public mutating func select(_ id: Prompt.ID?) {
        guard let id, self[id] != nil else { return }
        selected = id
        removeEmpty(except: id)
    }

    /// Call it when the editor opens, with the row that was selected in the history window: a prompt, or a copied text,
    /// which becomes a new prompt if there is none with this text. Without a row, the last prompt is shown again.
    public mutating func open(_ row: Entry?) {
        if let row, case .text(let text) = row.content {
            if let prompt = self[row.id] ?? all.first(where: { $0.text == text }) {
                select(prompt.id)
            } else {
                add(text)
            }
        } else if selected == nil {
            add()
        }
    }

    /// The new one comes first, as in the favorites.
    public mutating func add(_ text: String = "") {
        let new = Prompt(text: text)
        all.insert(new, at: 0)
        select(new.id)
    }

    public mutating func removeSelected() -> (prompt: Prompt, index: Int)? {
        guard let index = all.firstIndex(where: { $0.id == selected }) else { return nil }
        let removed = all.remove(at: index)
        selected = all.isEmpty ? nil : all[min(index, all.count - 1)].id
        return (removed, index)
    }

    public mutating func restore(_ prompt: Prompt, at index: Int) {
        all.insert(prompt, at: min(index, all.count))
        select(prompt.id)
    }

    /// `gap` counts the places between the rows, as SwiftUI does when a row is dropped.
    public mutating func move(from index: Int, to gap: Int) {
        let prompt = all.remove(at: index)
        all.insert(prompt, at: gap > index ? gap - 1 : gap)
    }

    /// Call it when the user leaves the editor: a prompt without a title and a text isn't worth keeping.
    public mutating func removeEmpty(except id: Prompt.ID? = nil) {
        all.removeAll { $0.isEmpty && $0.id != id }
        if let selected, self[selected] == nil { self.selected = all.first?.id }
    }
}
