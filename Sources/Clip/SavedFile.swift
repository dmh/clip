// One file in the Application Support folder of Clip, for the favorites or the prompts. It is not encrypted;
// only this Mac user can open the folder.

import Foundation

struct SavedFile {
    static let folder = URL.applicationSupportDirectory.appending(path: AppInfo.id)

    let name: String
    let folder: URL
    private var url: URL { folder.appending(path: name) }

    /// Nil when there is no file yet, or a damaged one.
    func load<Value>(_ decode: (Data) throws -> Value) -> Value? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        do {
            return try decode(Data(contentsOf: url))
        } catch {
            log.error("\(name, privacy: .public) not read: \(error.localizedDescription, privacy: .public)")
            // Move the file away, so the next save doesn't replace it.
            let time = Int(Date.now.timeIntervalSince1970)
            let place = url.deletingPathExtension().path + "-damaged-\(time)." + url.pathExtension
            try? FileManager.default.moveItem(atPath: url.path, toPath: place)
            return nil
        }
    }

    @discardableResult
    func save(_ data: () throws -> Data) -> Bool {
        do {
            try FileManager.default.createDirectory(
                at: folder, withIntermediateDirectories: true,
                attributes: [.posixPermissions: 0o700])
            try data().write(to: url, options: .atomic)
            return true
        } catch {
            log.error("\(name, privacy: .public) not saved: \(error.localizedDescription, privacy: .public)")
            return false
        }
    }
}
