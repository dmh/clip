// Keeps the prompts in a file. The editor changes them, and the history window shows them.

import ClipCore
import Foundation
import Observation

@MainActor
@Observable
final class PromptsStore {
    private(set) var prompts: Prompts
    private let file: SavedFile

    init(_ prompts: Prompts = Prompts(), folder: URL = SavedFile.folder) {
        self.prompts = prompts
        file = SavedFile(name: "prompts.json", folder: folder)
    }

    func load() {
        let saved = file.load { try JSONDecoder().decode([Prompt].self, from: $0) }
        if let saved { prompts = Prompts(saved) }
    }

    /// Saves at once, at each key press. Later is too late: an update stops Clip without a warning.
    func change(_ edit: (inout Prompts) -> Void) {
        let old = prompts.written
        edit(&prompts)
        let new = prompts.written
        guard new != old else { return }
        file.save {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
            return try encoder.encode(new)
        }
    }

    func removeSelected(_ undo: UndoManager?) {
        change { prompts in
            guard let removed = prompts.removeSelected() else { return }
            undo?.registerUndo(withTarget: self) { store in
                MainActor.assumeIsolated {
                    store.change { $0.restore(removed.prompt, at: removed.index) }
                }
            }
        }
    }
}
