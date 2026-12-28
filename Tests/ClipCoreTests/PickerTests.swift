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

@Test func markedEntriesArePastedOldestFirst() {
    var picker = Picker(history: entries(image(1), image(2), .text("a"), image(3)))
    picker.mark()
    picker.mark()
    picker.move(by: 1)
    picker.mark()
    picker.move(by: 2)
    picker.mark()
    #expect(picker.result.map(\.content) == [image(1), .text("a"), image(3)])
    #expect(picker.rows.map { picker.number(of: $0) } == [3, 2, nil, 1])
    picker.unmark()
    picker.unmark()
    #expect(picker.result.map(\.content) == [.text("a"), image(3)])
}

@Test func theFavoritesPasteOnlyTheSelectedRow() {
    let shared = entries(.text("b"), .text("a"))
    var picker = Picker(history: shared, favorites: Favorites(entries: shared))
    picker.mark()
    picker.switchList()
    picker.move(by: 1)
    picker.mark()
    #expect(picker.result.map(\.content) == [.text("b")])
    #expect(picker.rows.map { picker.number(of: $0) } == [nil, nil])
    picker.switchList()
    #expect(picker.result.map(\.content) == [.text("a")])
}

@Test func aFavoriteMovesInItsListAndStopsAtTheEnds() {
    let favorites = Favorites(entries: entries(.text("c"), .text("b"), .text("a")))
    var picker = Picker(history: entries(.text("x"), .text("y")), favorites: favorites)
    picker.moveFavorite(by: 1)
    #expect(picker.favorites == favorites)

    picker.switchList()
    picker.moveFavorite(by: -1)
    #expect(picker.favorites == favorites)
    picker.moveFavorite(by: 1)
    #expect(picker.favorites.entries.map(\.content) == [.text("b"), .text("a"), .text("c")])
    #expect(picker.current?.content == .text("a"))
    picker.moveFavorite(by: 1)
    picker.moveFavorite(by: 1)
    #expect(picker.favorites.entries.map(\.content) == [.text("b"), .text("c"), .text("a")])
}

@Test func aNewFavoriteIsSelectedInTheFavorites() {
    let old = Favorites(entries: entries(.text("old")))
    var picker = Picker(history: entries(.text("a"), .text("b")), favorites: old)
    picker.move(by: 1)
    picker.toggleFavorite()
    picker.switchList()
    #expect(picker.current?.content == .text("a"))
    #expect(picker.favorites.entries.map(\.content) == [.text("a"), .text("old")])
}

@Test func aRemovedFavoriteKeepsItsRowUntilTheWindowCloses() {
    let favorites = Favorites(entries: entries(.text("a"), .text("b")))
    var picker = Picker(favorites: favorites)
    picker.switchList()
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
    for _ in 1...2 {
        picker.move(by: 1)
        picker.mark()
        picker.toggleFavorite()
        #expect(picker.result.isEmpty)
        picker.switchList()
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
