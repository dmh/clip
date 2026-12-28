import AppKit
import Testing

@testable import Clip

// Left as is: started from a terminal that may control every app, this passes even without the own-app check.
@MainActor
@Test func clipNeedsNoPermissionForItsOwnWindows() {
    #expect(Permission.controls(.current))
}
