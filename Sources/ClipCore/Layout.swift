// Where a window goes for each action. Pure math on AppKit coordinates (Y grows upward).
// `newFrame` is the entry point; `keepInside` fixes a window that refused its new size;
// `flipped` converts to and from Accessibility coordinates (Y grows downward).

import CoreGraphics

public enum WindowAction: String, Sendable {
    case maximize, centerTwoThirds, previousDisplay, nextDisplay
}

public struct Display: Equatable, Sendable {
    public let frame: CGRect
    /// The frame without the menu bar and the Dock.
    public let visible: CGRect

    public init(frame: CGRect, visible: CGRect) {
        self.frame = frame
        self.visible = visible
    }
}

/// Free space under a centered window on a large wide display: a full-height window is too tall to read.
public struct BottomGap: Sendable {
    let share: CGFloat
    let minHeight: CGFloat

    /// `share`: the part of the height that stays free. `minHeight`: smaller displays get no gap.
    public init(share: CGFloat, minHeight: CGFloat) {
        self.share = share
        self.minHeight = minHeight
    }
}

public func newFrame(
    for action: WindowAction, window: CGRect, displays: [Display], centerGap: BottomGap
) -> (frame: CGRect, display: Display)? {
    guard let current = displays.max(by: { overlap($0, window) < overlap($1, window) }) else {
        return nil
    }
    switch action {
    case .maximize:
        return (current.visible, current)
    case .centerTwoThirds:
        return (centerTwoThirds(of: current.visible, centerGap), current)
    case .previousDisplay, .nextDisplay:
        let ordered = displays.sorted {
            ($0.frame.minX, $0.frame.minY) < ($1.frame.minX, $1.frame.minY)
        }
        guard ordered.count > 1, let index = ordered.firstIndex(of: current) else { return nil }
        let step = action == .nextDisplay ? 1 : ordered.count - 1
        let target = ordered[(index + step) % ordered.count]
        return (moved(window, from: current.visible, to: target.visible), target)
    }
}

public func keepInside(_ window: CGRect, _ area: CGRect) -> CGRect {
    // A window larger than the area keeps its left edge and its title bar in view.
    let x = max(min(window.minX, area.maxX - window.width), area.minX)
    let y = min(max(window.minY, area.minY), area.maxY - window.height)
    return CGRect(origin: CGPoint(x: x, y: y), size: window.size)
}

public func flipped(_ rect: CGRect, mainDisplayHeight: CGFloat) -> CGRect {
    CGRect(x: rect.minX, y: mainDisplayHeight - rect.maxY, width: rect.width, height: rect.height)
}

private func overlap(_ display: Display, _ window: CGRect) -> CGFloat {
    let shared = display.frame.intersection(window)
    return shared.width * shared.height
}

private func centerTwoThirds(of area: CGRect, _ gap: BottomGap) -> CGRect {
    if area.width >= area.height {
        let width = (area.width / 3).rounded(.down) * 2
        var frame = centered(CGSize(width: width, height: area.height), in: area)
        if area.height >= gap.minHeight {
            let free = (area.height * gap.share).rounded()
            frame.origin.y += free
            frame.size.height -= free
        }
        return frame
    }
    let height = (area.height / 3).rounded(.down) * 2
    return centered(CGSize(width: area.width, height: height), in: area)
}

private func centered(_ size: CGSize, in area: CGRect) -> CGRect {
    let width = min(size.width, area.width)
    let height = min(size.height, area.height)
    return CGRect(
        x: area.minX + ((area.width - width) / 2).rounded(.down),
        y: area.minY + ((area.height - height) / 2).rounded(.down),
        width: width, height: height)
}

private func moved(_ window: CGRect, from source: CGRect, to target: CGRect) -> CGRect {
    let x = Side(
        before: window.minX - source.minX, length: window.width, after: source.maxX - window.maxX)
    let y = Side(
        before: window.minY - source.minY, length: window.height, after: source.maxY - window.maxY)
    if x.fills, y.fills { return centered(window.size, in: target) }

    // Half a wide display must not become a full-height strip on a tall one, or the reverse.
    let turns = (source.width > source.height) != (target.width > target.height)
    let horizontal = x.placed(
        in: target.width, of: source.width, keepLength: turns && y.touchesOneEdge)
    let vertical = y.placed(
        in: target.height, of: source.height, keepLength: turns && x.touchesOneEdge)
    return CGRect(
        x: target.minX + horizontal.offset, y: target.minY + vertical.offset,
        width: horizontal.length, height: vertical.length)
}

/// A window along one axis of a display: the free space before it, its length, the space after it.
private struct Side {
    let before: CGFloat
    let length: CGFloat
    let after: CGFloat

    private static let tolerance: CGFloat = 4
    private var atStart: Bool { before <= Self.tolerance }
    private var atEnd: Bool { after <= Self.tolerance }
    var fills: Bool { atStart && atEnd }
    var touchesOneEdge: Bool { atStart != atEnd }

    func placed(
        in target: CGFloat, of source: CGFloat, keepLength: Bool
    ) -> (offset: CGFloat, length: CGFloat) {
        if fills, !keepLength { return (0, target) }
        let size = min(length, target)
        let free = target - size
        if fills { return ((free / 2).rounded(.down), size) }
        if atStart { return (0, size) }
        if atEnd { return (free, size) }
        let middle = (before + length / 2) / source * target
        return (min(max((middle - size / 2).rounded(), 0), free), size)
    }
}
