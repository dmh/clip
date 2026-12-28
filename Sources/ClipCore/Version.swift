// Which version a release page on GitHub is about, and which of two versions is newer.

import Foundation

/// "1.2.3" for the address `…/releases/tag/1.2.3` or `…/releases/tag/v1.2.3`, nil for any other page.
public func releaseVersion(in page: URL) -> String? {
    guard page.deletingLastPathComponent().lastPathComponent == "tag" else { return nil }
    let tag = page.lastPathComponent
    let version = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
    return version.first?.isNumber == true ? version : nil
}

public func isNewer(_ version: String, than other: String) -> Bool {
    version.compare(other, options: .numeric) == .orderedDescending
}
