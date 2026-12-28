import ClipCore
import Foundation
import Testing

@testable import Clip

@MainActor
private func withFolder(_ test: (URL) throws -> Void) throws {
    let folder = FileManager.default.temporaryDirectory.appending(path: "clip-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: folder) }
    try test(folder)
}

@MainActor
private func example() -> Favorites {
    var history = History(limits: Config.history)
    history.add(.text("a prompt"), date: .now, app: "Notes")
    history.add(.image(png: Data([1, 2, 3]), width: 4, height: 5), date: .now, app: nil)
    return Favorites(entries: history.entries)
}

@MainActor
@Test func favoritesAreThereAfterARestart() throws {
    try withFolder { folder in
        FavoritesStore(folder: folder).save(example(), thumbnails: [:])
        let mode = try FileManager.default.attributesOfItem(atPath: folder.path)[.posixPermissions]
        #expect(mode as? Int == 0o700)

        let next = FavoritesStore(folder: folder)
        next.load()
        #expect(next.favorites.entries.map(\.content) == example().entries.map(\.content))
        #expect(next.favorites.entries.last?.app == "Notes")
    }
}

@MainActor
@Test func aDamagedFileIsKept() throws {
    try withFolder { folder in
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data("damaged".utf8).write(to: folder.appending(path: "favorites.plist"))
        let store = FavoritesStore(folder: folder)
        store.load()
        store.save(example(), thumbnails: [:])
        let files = try FileManager.default.contentsOfDirectory(atPath: folder.path)
        let damaged = try #require(files.first { $0.hasPrefix("favorites-damaged-") })
        #expect(try Data(contentsOf: folder.appending(path: damaged)) == Data("damaged".utf8))
        #expect(files.contains("favorites.plist"))
    }
}
