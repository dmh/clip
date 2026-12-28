// Keeps the favorites in one file in the user's Application Support folder. The file is not encrypted;
// only this Mac user can open its folder.

import AppKit
import ClipCore

@MainActor
final class FavoritesStore {
    private(set) var favorites = Favorites()
    private(set) var thumbnails: [Entry.ID: CGImage] = [:]
    private let folder: URL
    private var file: URL { folder.appending(path: "favorites.plist") }

    init(folder: URL = .applicationSupportDirectory.appending(path: AppInfo.id)) {
        self.folder = folder
    }

    func load() {
        guard FileManager.default.fileExists(atPath: file.path) else { return }
        do {
            let entries = try PropertyListDecoder().decode([Entry].self, from: Data(contentsOf: file))
            favorites = Favorites(entries: entries)
        } catch {
            log.error("favorites not read: \(error.localizedDescription, privacy: .public)")
            // Move the file away, so the next save doesn't replace it.
            let name = "favorites-damaged-\(Int(Date.now.timeIntervalSince1970)).plist"
            try? FileManager.default.moveItem(at: file, to: folder.appending(path: name))
        }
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
        do {
            try FileManager.default.createDirectory(
                at: folder, withIntermediateDirectories: true,
                attributes: [.posixPermissions: 0o700])
            let encoder = PropertyListEncoder()
            encoder.outputFormat = .binary
            try encoder.encode(new.entries).write(to: file, options: .atomic)
            log.notice("saved \(new.entries.count) favorites")
        } catch {
            log.error("favorites not saved: \(error.localizedDescription, privacy: .public)")
        }
    }
}
