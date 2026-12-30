// Keeps the favorites in a file, and their thumbnails in memory.

import AppKit
import ClipCore

@MainActor
final class FavoritesStore {
    private(set) var favorites = Favorites()
    private(set) var thumbnails: [Entry.ID: CGImage] = [:]
    private let file: SavedFile

    init(folder: URL = SavedFile.folder) {
        file = SavedFile(name: "favorites.plist", folder: folder)
    }

    func load() {
        let saved = file.load { try PropertyListDecoder().decode([Entry].self, from: $0) }
        guard let saved else { return }
        favorites = Favorites(entries: saved)
        for entry in favorites.entries {
            guard case .image(let png, _, _) = entry.content else { continue }
            Task {
                let image = await Task.detached { DecodedImage(png, isPNG: true) }.value
                thumbnails[entry.id] = image?.thumbnail
            }
        }
    }

    /// `shown` has the thumbnails of the history, for images that are new here.
    func save(_ new: Favorites, thumbnails shown: [Entry.ID: CGImage]) {
        favorites = new
        let ids = Set(new.entries.map(\.id))
        thumbnails = thumbnails.merging(shown) { old, _ in old }.filter { ids.contains($0.key) }
        let isSaved = file.save {
            let encoder = PropertyListEncoder()
            encoder.outputFormat = .binary
            return try encoder.encode(new.entries)
        }
        if isSaved { log.notice("saved \(new.entries.count) favorites") }
    }
}
