// `Picker`: the state of the open history window: the shown list, the selected and marked rows, the
// favorites, and what to paste.
// `pastes`: the separate pastes needed for a mix of texts and images.

public struct Picker: Sendable {
    public enum List: Sendable {
        case history, favorites
    }

    public private(set) var list = List.history
    public private(set) var favorites: Favorites
    private let history: [Entry]
    /// A removed favorite keeps its row until the window closes, so a second press brings it back.
    private var favoriteRows: [Entry]
    private var selection: [List: Int] = [:]
    /// Rows of the history, in the order in which the user marked them.
    private var marked: [Entry.ID] = []

    public init(history: [Entry] = [], favorites: Favorites = Favorites()) {
        self.history = history
        self.favorites = favorites
        favoriteRows = favorites.entries
    }

    public var rows: [Entry] { list == .history ? history : favoriteRows }

    public var selected: Int { selection[list, default: 0] }

    public var current: Entry? {
        rows.indices.contains(selected) ? rows[selected] : nil
    }

    /// The marked rows of the shown list, in the paste order. The favorites have none.
    public var markedRows: [Entry] {
        list == .history ? marked.compactMap { id in history.first { $0.id == id } } : []
    }

    /// The marked rows, or without marks the selected row.
    public var result: [Entry] {
        markedRows.isEmpty ? current.map { [$0] } ?? [] : markedRows
    }

    /// The place of a marked row in the paste order, from 1.
    public func number(of entry: Entry) -> Int? {
        markedRows.firstIndex { $0.id == entry.id }.map { $0 + 1 }
    }

    public mutating func show(_ list: List) {
        self.list = list
    }

    public mutating func move(by step: Int) {
        guard !rows.isEmpty else { return }
        selection[list] = (selected + step + rows.count) % rows.count
    }

    public mutating func select(_ index: Int) {
        if rows.indices.contains(index) { selection[list] = index }
    }

    /// A new mark gets the next number. When a mark goes, the later ones count one less.
    public mutating func toggleMark() {
        guard list == .history, let current else { return }
        if let index = marked.firstIndex(of: current.id) {
            marked.remove(at: index)
        } else {
            marked.append(current.id)
        }
    }

    public mutating func toggleFavorite() {
        guard let current else { return }
        favorites.toggle(current)
        if !favoriteRows.contains(where: { $0.content == current.content }) {
            favoriteRows.insert(current, at: 0)
            selection[.favorites] = 0
        }
        orderFavorites()
    }

    /// Moves the selected favorite to the top of its list. It stays selected.
    public mutating func moveToTop() {
        guard list == .favorites, let current else { return }
        favoriteRows.remove(at: selected)
        favoriteRows.insert(current, at: 0)
        selection[.favorites] = 0
        orderFavorites()
    }

    private mutating func orderFavorites() {
        favorites = Favorites(entries: favoriteRows.filter(favorites.contains))
    }
}

public enum Paste: Equatable, Sendable {
    case text(String)
    case images([Entry])
}

/// Joins neighbors of the same kind: one paste can hold several texts or several images, not both.
/// Each text and each group of images starts on its own line.
public func pastes(for entries: [Entry]) -> [Paste] {
    var result: [Paste] = []
    for entry in entries {
        switch (entry.content, result.last) {
        case (.text(let text), .text(let before)):
            result[result.count - 1] = .text(before + "\n" + text)
        case (.text(let text), .images):
            result.append(.text("\n" + text))
        case (.text(let text), nil):
            result.append(.text(text))
        case (.image, .images(let before)):
            result[result.count - 1] = .images(before + [entry])
        case (.image, .text(let before)):
            result[result.count - 1] = .text(before + "\n")
            result.append(.images([entry]))
        case (.image, nil):
            result.append(.images([entry]))
        }
    }
    return result
}
