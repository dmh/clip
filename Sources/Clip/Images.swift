// Image work: `DecodedImage` turns clipboard data into PNG with a thumbnail (slow, so call it off the
// main thread). `ImageFiles` writes images to a private folder, needed to paste several at once.

import AppKit
import ClipCore
import ImageIO

struct DecodedImage: @unchecked Sendable {
    let png: Data
    let width: Int
    let height: Int
    let thumbnail: CGImage

    init?(_ data: Data, isPNG: Bool) {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
            let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
            let width = properties[kCGImagePropertyPixelWidth] as? Int,
            let height = properties[kCGImagePropertyPixelHeight] as? Int,
            let thumbnail = CGImageSourceCreateThumbnailAtIndex(
                source, 0,
                [
                    kCGImageSourceCreateThumbnailFromImageAlways: true,
                    kCGImageSourceThumbnailMaxPixelSize: 200,
                ] as CFDictionary),
            let png = isPNG ? data : Self.png(from: source)
        else { return nil }
        self.png = png
        self.width = width
        self.height = height
        self.thumbnail = thumbnail
    }

    private static func png(from source: CGImageSource) -> Data? {
        let data = NSMutableData()
        guard let target = CGImageDestinationCreateWithData(data, "public.png" as CFString, 1, nil)
        else { return nil }
        CGImageDestinationAddImageFromSource(target, source, 0, nil)
        return CGImageDestinationFinalize(target) ? data as Data : nil
    }
}

enum ImageFiles {
    private static let folder = FileManager.default.temporaryDirectory.appending(path: "local.clip")

    static func write(_ entry: Entry) -> URL? {
        guard case .image(let png, _, _) = entry.content else { return nil }
        let file = folder.appending(path: "image-\(entry.id.uuidString.prefix(8)).png")
        do {
            try FileManager.default.createDirectory(
                at: folder, withIntermediateDirectories: true,
                attributes: [.posixPermissions: 0o700])
            try png.write(to: file)
            return file
        } catch {
            log.error("image file not written: \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }

    static func removeAll() {
        try? FileManager.default.removeItem(at: folder)
    }
}
