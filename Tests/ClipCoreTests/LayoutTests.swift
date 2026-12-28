import ClipCore
import CoreGraphics
import Testing

// A wide display above, the laptop as the main display, and a tall display on the right.
private let wide = Display(
    frame: CGRect(x: -1048, y: 982, width: 2560, height: 1440),
    visible: CGRect(x: -1048, y: 982, width: 2560, height: 1440))
private let laptop = Display(
    frame: CGRect(x: 0, y: 0, width: 1512, height: 982),
    visible: CGRect(x: 53, y: 0, width: 1459, height: 948))
private let tall = Display(
    frame: CGRect(x: 1512, y: -55, width: 1440, height: 2560),
    visible: CGRect(x: 1512, y: -55, width: 1440, height: 2560))
private let displays = [laptop, tall, wide]
private let gap = BottomGap(share: 1.0 / 6, minHeight: 1200)

private func frame(_ action: WindowAction, _ window: CGRect) -> CGRect? {
    newFrame(for: action, window: window, displays: displays, centerGap: gap)?.frame
}

private func small(on display: Display) -> CGRect {
    CGRect(x: display.visible.midX - 200, y: display.visible.midY - 150, width: 400, height: 300)
}

@Test func maximizeFillsTheVisibleArea() {
    #expect(frame(.maximize, small(on: laptop)) == laptop.visible)
    #expect(frame(.maximize, small(on: tall)) == tall.visible)
}

@Test func theDisplayWithTheLargestPartOfTheWindowCounts() {
    let mostlyOnTall = CGRect(x: 1400, y: 100, width: 600, height: 400)
    #expect(frame(.maximize, mostlyOnTall) == tall.visible)
}

@Test func centerTwoThirdsLeavesAGapOnlyUnderALargeWideDisplay() {
    #expect(
        frame(.centerTwoThirds, small(on: wide))
            == CGRect(x: -621, y: 1222, width: 1706, height: 1200))
    #expect(
        frame(.centerTwoThirds, small(on: laptop)) == CGRect(x: 296, y: 0, width: 972, height: 948))
    #expect(
        frame(.centerTwoThirds, small(on: tall))
            == CGRect(x: 1512, y: 372, width: 1440, height: 1706))
}

@Test func displaysGoLeftToRightAndWrapAround() {
    func target(_ action: WindowAction, from display: Display) -> Display? {
        newFrame(for: action, window: small(on: display), displays: displays, centerGap: gap)?.display
    }
    #expect(target(.nextDisplay, from: wide) == laptop)
    #expect(target(.nextDisplay, from: laptop) == tall)
    #expect(target(.nextDisplay, from: tall) == wide)
    #expect(target(.previousDisplay, from: wide) == tall)
    #expect(target(.previousDisplay, from: tall) == laptop)
}

@Test func aFreeWindowKeepsItsSizeAndPlace() {
    #expect(frame(.nextDisplay, small(on: laptop)) == small(on: tall))
}

@Test func aHalfStaysAHalfOnADisplayOfTheSameShape() {
    let leftHalf = CGRect(x: -1048, y: 982, width: 1280, height: 1440)
    #expect(frame(.nextDisplay, leftHalf) == CGRect(x: 53, y: 0, width: 1280, height: 948))
}

@Test func aHalfKeepsItsHeightOnATallDisplay() {
    let rightHalf = CGRect(x: 783, y: 0, width: 729, height: 948)
    #expect(frame(.nextDisplay, rightHalf) == CGRect(x: 2223, y: 751, width: 729, height: 948))
}

@Test func aMaximizedWindowIsCenteredAndCutToFit() {
    #expect(
        frame(.nextDisplay, laptop.visible) == CGRect(x: 1512, y: 751, width: 1440, height: 948))
    #expect(
        frame(.previousDisplay, laptop.visible)
            == CGRect(x: -498, y: 1228, width: 1459, height: 948))
}

@Test func oneDisplayHasNoNextDisplay() {
    #expect(newFrame(for: .nextDisplay, window: small(on: laptop), displays: [laptop], centerGap: gap) == nil)
}

@Test func aWindowThatRefusedItsSizeStaysInside() {
    let tooWide = CGRect(x: 1000, y: 100, width: 800, height: 300)
    #expect(keepInside(tooWide, laptop.visible).maxX == laptop.visible.maxX)
    let tooTall = CGRect(x: 100, y: 0, width: 300, height: 1200)
    #expect(keepInside(tooTall, laptop.visible).maxY == laptop.visible.maxY)
}

@Test func flippingTwiceGivesTheSameFrame() {
    let below = flipped(laptop.visible, mainDisplayHeight: 982)
    #expect(below == CGRect(x: 53, y: 34, width: 1459, height: 948))
    #expect(flipped(below, mainDisplayHeight: 982) == laptop.visible)
}
