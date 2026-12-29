// `Entry`: one copied text or image.
// `History`: the copies, newest first, within the limits. Only in memory: a file with everything that the user
// copies would be the biggest risk of this app.
// `Favorites`: the entries that the user keeps, newest first. `FavoritesStore` saves them.

import Foundation

public struct Entry: Identifiable, Equatable, Codable, Sendable {
    public enum Content: Equatable, Codable, Sendable {
        case text(String)
        case image(png: Data, width: Int, height: Int)
    }

    public let id: UUID
    public let content: Content
    public let date: Date
    /// The app that was in front.
    public let app: String?

    public var isImage: Bool {
        if case .image = content { true } else { false }
    }
}

public struct Limits: Sendable {
    public let texts: Int
    public let images: Int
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

    public init(limits: Limits) {
        self.limits = limits
    }

    @discardableResult
    public mutating func add(_ content: Entry.Content, date: Date, app: String?) -> Entry.ID {
        let entry = Entry(id: UUID(), content: content, date: date, app: app)
        entries.removeAll { $0.content == content }
        entries.insert(entry, at: 0)
        removeOldest()
        return entry.id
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

public struct Favorites: Equatable, Sendable {
    public private(set) var entries: [Entry]

    public init(entries: [Entry] = []) {
        self.entries = entries
    }

    /// Compares the content: a new copy of a favorite is a favorite too.
    public func contains(_ entry: Entry) -> Bool {
        entries.contains { $0.content == entry.content }
    }

    public mutating func toggle(_ entry: Entry) {
        if contains(entry) {
            entries.removeAll { $0.content == entry.content }
        } else {
            entries.insert(entry, at: 0)
        }
    }
}
