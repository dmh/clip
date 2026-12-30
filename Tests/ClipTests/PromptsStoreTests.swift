import ClipCore
import Foundation
import Testing

@testable import Clip

@MainActor
private func saved(in folder: URL) -> [Prompt] {
    let store = PromptsStore(folder: folder)
    store.load()
    return store.prompts.all
}

@MainActor
@Test func eachChangeOfAPromptIsSavedAtOnce() throws {
    try withFolder { folder in
        let store = PromptsStore(folder: folder)
        store.change { $0.add() }
        #expect(!FileManager.default.fileExists(atPath: folder.appending(path: "prompts.json").path))

        let id = try #require(store.prompts.selected)
        store.change { $0[id]?.title = "Review" }
        store.change { $0[id]?.text = "Use --force?\n\"No\"" }
        #expect(saved(in: folder) == store.prompts.all)
        store.change { $0.add() }
        #expect(saved(in: folder).map(\.title) == ["Review"])
    }
}

@MainActor
@Test func undoBringsBackARemovedPromptInTheFileToo() throws {
    try withFolder { folder in
        let store = PromptsStore(folder: folder)
        store.change { $0 = Prompts([Prompt(text: "a"), Prompt(text: "b")]) }
        let undo = UndoManager()
        store.removeSelected(undo)
        #expect(saved(in: folder).map(\.text) == ["b"])
        undo.undo()
        #expect(saved(in: folder).map(\.text) == ["a", "b"])
    }
}
