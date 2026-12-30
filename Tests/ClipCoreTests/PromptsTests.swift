import ClipCore
import Testing

private func prompts(_ texts: String...) -> Prompts {
    Prompts(texts.map { Prompt(text: $0) })
}

extension Prompts {
    fileprivate var texts: [String] { all.map(\.text) }
}

@Test func aPromptHasTheNameOfItsTitleOrItsFirstLine() {
    #expect(Prompt(title: " Review ", text: "a").name == "Review")
    #expect(Prompt(title: " ", text: "\n  first\nsecond").name == "first")
    #expect(Prompt(text: " \n ").name == nil)
}

@Test func theHistoryWindowShowsThePromptsThatHaveAText() {
    let list = Prompts([Prompt(title: "Only a title"), Prompt(title: "Review", text: "Review it.")])
    #expect(list.entries.map(\.title) == ["Review"])
    #expect(list.entries.map(\.content) == [.text("Review it.")])
    #expect(list.written.count == 2)
}

@Test func theEditorOpensWithAPromptInAnyCase() {
    var list = Prompts()
    list.open(nil)
    #expect(list.texts == [""])
    #expect(list.selected == list.all[0].id)

    // Two prompts can have the same text.
    list = prompts("a", "a", "b")
    list.open(list.entries[1])
    #expect(list.selected == list.all[1].id)
    list.open(nil)
    #expect(list.selected == list.all[1].id)
    #expect(list.texts == ["a", "a", "b"])
}

@Test func aCopiedTextBecomesAPromptOnlyOnce() {
    var history = History(limits: Limits(texts: 9, images: 9, imageBytes: 9))
    history.add(.text("copied"), date: .now, app: nil)
    var list = prompts("a")
    list.open(history.entries[0])
    #expect(list.texts == ["copied", "a"])
    #expect(list.current?.text == "copied")

    list.select(list.all[1].id)
    list.open(history.entries[0])
    #expect(list.texts == ["copied", "a"])
    #expect(list.current?.text == "copied")
}

@Test func anEmptyPromptGoesWhenTheUserLeavesIt() {
    var list = prompts("a", "b")
    list.add()
    #expect(list.texts == ["", "a", "b"])
    #expect(list.selected == list.all[0].id)
    #expect(list.written.map(\.text) == ["a", "b"])
    list.select(list.all[2].id)
    #expect(list.texts == ["a", "b"])
    #expect(list.current?.text == "b")

    list.add()
    list.add()
    #expect(list.texts == ["", "a", "b"])
    list.removeEmpty()
    #expect(list.texts == ["a", "b"])
    #expect(list.current?.text == "a")
}

@Test func removedPromptsComeBackInTheirPlaces() {
    var list = prompts("a", "b", "c")
    list.select(list.all[1].id)
    var removed: [(prompt: Prompt, index: Int)] = []
    var selected: [String?] = []
    while let next = list.removeSelected() {
        removed.append(next)
        selected.append(list.current?.text)
    }
    #expect(removed.map(\.prompt.text) == ["b", "c", "a"])
    #expect(selected == ["c", "a", nil])
    for next in removed.reversed() { list.restore(next.prompt, at: next.index) }
    #expect(list.texts == ["a", "b", "c"])
    #expect(list.current?.text == "b")
}

@Test func aLateChangeDoesNotBringBackARemovedPrompt() {
    var list = prompts("a", "b")
    let gone = list.all[0].id
    _ = list.removeSelected()
    list[gone]?.text = "late"
    list.select(gone)
    list.select(nil)
    #expect(list.texts == ["b"])
    #expect(list.current?.text == "b")
}

@Test func aPromptMovesToTheGapWhereItIsDropped() {
    var list = prompts("a", "b", "c")
    list.move(from: 0, to: 3)
    #expect(list.texts == ["b", "c", "a"])
    list.move(from: 2, to: 0)
    #expect(list.texts == ["a", "b", "c"])
    // The gaps before and after a row are its own place.
    list.move(from: 1, to: 1)
    list.move(from: 1, to: 2)
    #expect(list.texts == ["a", "b", "c"])
}
