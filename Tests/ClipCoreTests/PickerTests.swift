import ClipCore
import Foundation
import Testing

private func entries(_ contents: Entry.Content...) -> [Entry] {
    var history = History(limits: Limits(texts: 99, images: 99, imageBytes: 9999))
    for content in contents { history.add(content, date: .now, app: nil) }
    return history.entries
}

private func image(_ byte: UInt8) -> Entry.Content {
    .image(png: Data([byte]), width: 1, height: 1)
}

@Test func thePickerGoesAroundInBothDirections() {
    var picker = Picker(history: entries(.text("a"), .text("b"), .text("c")))
    #expect(picker.result.map(\.content) == [.text("c")])
    picker.move(by: -1)
    #expect(picker.result.map(\.content) == [.text("a")])
    picker.move(by: 1)
    #expect(picker.result.map(\.content) == [.text("c")])
}

@Test func markedEntriesArePastedInTheOrderOfTheirMarks() {
    var picker = Picker(history: entries(image(1), image(2), .text("a"), image(3)))
    picker.move(by: 1)
    picker.toggleMark()
    picker.move(by: 2)
    picker.toggleMark()
    picker.move(by: 1)
    picker.toggleMark()
    #expect(picker.result.map(\.content) == [.text("a"), image(1), image(3)])
    #expect(picker.rows.map { picker.number(of: $0) } == [3, 1, nil, 2])
    // Without the first mark, the others count from 1 again, and a new one comes last.
    picker.move(by: 1)
    picker.toggleMark()
    #expect(picker.rows.map { picker.number(of: $0) } == [2, nil, nil, 1])
    picker.toggleMark()
    #expect(picker.result.map(\.content) == [image(1), image(3), .text("a")])
}

@Test func theListsGoAroundInBothDirections() {
    var picker = Picker()
    picker.moveList(by: -1)
    #expect(picker.list == .prompts)
    picker.moveList(by: 1)
    #expect(picker.list == .history)
    picker.moveList(by: 1)
    #expect(picker.list == .favorites)
}

@Test func thePromptsPasteOnlyTheSelectedRow() {
    let prompts = Prompts([Prompt(text: "other"), Prompt(title: "Fix", text: "fix it")]).entries
    var picker = Picker(history: entries(image(1)), prompts: prompts)
    picker.toggleMark()
    picker.show(.prompts)
    picker.move(by: 1)
    picker.toggleMark()
    picker.toggleFavorite()
    #expect(picker.result.map(\.content) == [.text("fix it")])
    #expect(picker.rows.map { picker.number(of: $0) } == [nil, nil])
    #expect(picker.favorites.entries.isEmpty)
    picker.show(.history)
    #expect(picker.result.map(\.content) == [image(1)])
}

@Test func theEditorTakesNoImageAndNoFavorite() {
    let copies = entries(.text("a"), image(1))
    var picker = Picker(history: copies, favorites: Favorites(entries: copies))
    #expect(!picker.opensEditor)
    picker.move(by: 1)
    #expect(picker.opensEditor)
    picker.show(.favorites)
    picker.move(by: 1)
    #expect(picker.current?.content == .text("a"))
    #expect(!picker.opensEditor)
    // Without any prompt, it opens for the first one.
    picker.show(.prompts)
    #expect(picker.opensEditor)
}

@Test func thePromptsEditorGetsNoImages() {
    let copies = entries(.text("a"), image(1), .text("b"), image(2))
    var picker = Picker(history: copies, takesImages: false)
    #expect(picker.current?.content == image(2))
    #expect(picker.result.isEmpty)
    for _ in copies {
        picker.toggleMark()
        picker.move(by: 1)
    }
    #expect(picker.result.map(\.content) == [.text("b"), .text("a")])
}

@Test func theFavoritesPasteOnlyTheSelectedRow() {
    let shared = entries(.text("b"), .text("a"))
    var picker = Picker(history: shared, favorites: Favorites(entries: shared))
    picker.toggleMark()
    picker.show(.favorites)
    picker.move(by: 1)
    picker.toggleMark()
    #expect(picker.result.map(\.content) == [.text("b")])
    #expect(picker.rows.map { picker.number(of: $0) } == [nil, nil])
    picker.show(.history)
    #expect(picker.result.map(\.content) == [.text("a")])
}

@Test func aFavoriteMovesToTheTopAndStaysSelected() {
    let favorites = Favorites(entries: entries(.text("c"), .text("b"), .text("a")))
    var picker = Picker(history: entries(.text("x"), .text("y")), favorites: favorites)
    picker.move(by: 1)
    picker.moveToTop()
    #expect(picker.favorites == favorites)

    picker.show(.favorites)
    picker.move(by: 2)
    picker.moveToTop()
    #expect(picker.favorites.entries.map(\.content) == [.text("c"), .text("a"), .text("b")])
    #expect(picker.current?.content == .text("c"))
    picker.moveToTop()
    #expect(picker.favorites.entries.map(\.content) == [.text("c"), .text("a"), .text("b")])
}

@Test func aNewFavoriteIsSelectedInTheFavorites() {
    let old = Favorites(entries: entries(.text("old")))
    var picker = Picker(history: entries(.text("a"), .text("b")), favorites: old)
    picker.move(by: 1)
    picker.toggleFavorite()
    picker.show(.favorites)
    #expect(picker.current?.content == .text("a"))
    #expect(picker.favorites.entries.map(\.content) == [.text("a"), .text("old")])
}

@Test func aFavoriteRemovedInTheHistoryIsGoneFromTheFavorites() {
    let copies = entries(.text("a"), .text("b"), .text("c"))
    var picker = Picker(history: copies, favorites: Favorites(entries: copies))
    picker.show(.favorites)
    picker.move(by: -1)
    picker.show(.history)
    picker.toggleFavorite()
    picker.show(.favorites)
    #expect(picker.rows.map(\.content) == [.text("b"), .text("a")])
    #expect(picker.favorites.entries == picker.rows)
    // The row that was selected there had the last index, which is gone now.
    #expect(picker.current?.content == .text("b"))

    // A second press makes it a favorite again.
    picker.show(.history)
    picker.toggleFavorite()
    #expect(picker.favorites.entries == copies)
}

@Test func aFavoriteRemovedInItsListKeepsItsRow() {
    let favorites = Favorites(entries: entries(.text("a"), .text("b")))
    var picker = Picker(favorites: favorites)
    picker.show(.favorites)
    picker.move(by: 1)
    picker.toggleFavorite()
    #expect(picker.favorites.entries.map(\.content) == [.text("b")])
    #expect(picker.rows.count == 2)
    picker.toggleFavorite()
    #expect(picker.favorites == favorites)
}

@Test func aNewCopyOfAFavoriteIsAFavorite() {
    var favorites = Favorites(entries: entries(.text("a")))
    let copy = entries(.text("a"))[0]
    #expect(favorites.contains(copy))
    favorites.toggle(copy)
    #expect(favorites.entries.isEmpty)
}

@Test func emptyListsPasteNothing() {
    var picker = Picker()
    for list in Picker.List.allCases {
        picker.show(list)
        picker.move(by: 1)
        picker.toggleMark()
        picker.moveToTop()
        picker.toggleFavorite()
        #expect(picker.result.isEmpty)
    }
}

@Test func aMixIsPastedInStepsOnSeparateLines() {
    let mix = Array(
        entries(.text("a"), .text("b"), image(1), image(2), .text("c"), image(3)).reversed())
    #expect(
        pastes(for: mix) == [
            .text("a\nb\n"), .images([mix[2], mix[3]]), .text("\nc\n"), .images([mix[5]]),
        ])
    #expect(pastes(for: [mix[0]]) == [.text("a")])
    #expect(pastes(for: []).isEmpty)
}
