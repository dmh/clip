import AppKit
import Testing

@testable import Clip

@MainActor
@Test func clipNeedsNoPermissionForItsOwnWindows() {
    #expect(Permission.controls(.current))
}
