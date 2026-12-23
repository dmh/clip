// `History`: the copied texts and images, newest first, within the limits. Memory only.
// `Picker`: the state of the open history window: selected row, marked rows, what to paste.
// `pastes`: the separate pastes needed for a mix of texts and images.

import Foundation

public struct Entry: Identifiable, Equatable, Sendable {
    public enum Content: Equatable, Sendable {
        case text(String)
        case image(png: Data, width: Int, height: Int)
    }

    /// Grows with each copy, so a lower id is an older copy.
    public let id: Int
    public let content: Content
    public let date: Date
    /// The app that was in front.
    public let app: String?

    public var isImage: Bool {
        if case .image = content { true } else { false }
    }
}

public struct Limits: Sendable {
    let texts: Int
    let images: Int
    let imageBytes: Int

    public init(texts: Int, images: Int, imageBytes: Int) {
        self.texts = texts
        self.images = images
        self.imageBytes = imageBytes
    }
}

public struct History: Sendable {
    public private(set) var entries: [Entry] = []
    private let limits: Limits
    private var lastID = 0

    public init(limits: Limits) {
        self.limits = limits
    }

    @discardableResult
    public mutating func add(_ content: Entry.Content, date: Date, app: String?) -> Entry.ID {
        lastID += 1
        entries.removeAll { $0.content == content }
        entries.insert(Entry(id: lastID, content: content, date: date, app: app), at: 0)
        removeOldest()
        return lastID
    }

    public mutating func clear() {
        entries = []
    }

    private mutating func removeOldest() {
        var texts = 0
        var images = 0
        var bytes = 0
        entries = entries.filter { entry in
            guard case .image(let png, _, _) = entry.content else {
                texts += 1
                return texts <= limits.texts
            }
            images += 1
            bytes += png.count
            return images == 1 || (images <= limits.images && bytes <= limits.imageBytes)
        }
    }
}

public struct Picker: Sendable {
    public let entries: [Entry]
    public private(set) var selected = 0
    private var marked: Set<Entry.ID> = []

    public init(entries: [Entry]) {
        self.entries = entries
    }

    public var current: Entry? {
        entries.indices.contains(selected) ? entries[selected] : nil
    }

    /// The marked entries, oldest first. Without marks, the selected entry.
    public var result: [Entry] {
        marked.isEmpty ? current.map { [$0] } ?? [] : markedEntries
    }

    /// The place of a marked entry in the paste order, from 1.
    public func number(of entry: Entry) -> Int? {
        guard marked.contains(entry.id) else { return nil }
        return markedEntries.firstIndex(of: entry).map { $0 + 1 }
    }

    public mutating func move(by step: Int) {
        guard !entries.isEmpty else { return }
        selected = (selected + step + entries.count) % entries.count
    }

    public mutating func select(_ index: Int) {
        if entries.indices.contains(index) { selected = index }
    }

    /// Chooses one row and drops the marks. Returns false when the row doesn't exist.
    public mutating func choose(_ index: Int) -> Bool {
        guard entries.indices.contains(index) else { return false }
        selected = index
        marked = []
        return true
    }

    public mutating func mark() {
        if let current { marked.insert(current.id) }
    }

    public mutating func unmark() {
        if let current { marked.remove(current.id) }
    }

    private var markedEntries: [Entry] {
        entries.filter { marked.contains($0.id) }.sorted { $0.id < $1.id }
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
