import Foundation
import Testing

@testable import Clip

@MainActor
private func run(_ script: String) async throws {
    let file = FileManager.default.temporaryDirectory.appending(path: "clip-\(UUID().uuidString).sh")
    defer { try? FileManager.default.removeItem(at: file) }
    try Data(script.utf8).write(to: file)
    try await Updater.run(file)
}

/// One test for both, because every run writes to the same file.
@MainActor
@Test func theScriptKnowsWhereClipIsAndSaysWhyItFails() async throws {
    // Left as is: in a test, this is the folder of Apple's test runner, so the path has no ' to escape.
    try await run("[ \"$CLIP_APP\" = '\(Bundle.main.bundlePath)' ]")
    let error = await #expect(throws: (any Error).self) {
        try await run("echo Downloading; echo 'No connection.' >&2; exit 1")
    }
    #expect(error?.localizedDescription == "No connection.")
}

@MainActor
@Test(arguments: [nil, URL(filePath: "/old place/Clip.app/Contents/Resources/install.sh")])
func anUpdateAfterAMoveSaysWhatToDo(_ script: URL?) async {
    let error = await #expect(throws: (any Error).self) { try await Updater.run(script) }
    #expect(error?.localizedDescription.hasPrefix("Clip is in another folder now.") == true)
}
