// The shortcuts and limits. Change them here; there is no settings window.

import Carbon.HIToolbox
import ClipCore

enum Config {
    static let windowShortcuts: [(Shortcut, WindowAction)] = [
        (Shortcut(key: kVK_UpArrow, keyName: "↑", modifiers: controlKey | optionKey), .maximize),
        (
            Shortcut(key: kVK_DownArrow, keyName: "↓", modifiers: controlKey | optionKey),
            .centerTwoThirds
        ),
        (
            Shortcut(key: kVK_LeftArrow, keyName: "←", modifiers: controlKey | optionKey),
            .previousDisplay
        ),
        (Shortcut(key: kVK_RightArrow, keyName: "→", modifiers: controlKey | optionKey), .nextDisplay),
    ]

    /// "Center two thirds" on a wide display that is at least `minHeight` points high.
    static let centerGap = BottomGap(share: 1.0 / 10, minHeight: 1200)

    /// Seconds to wait for an app that doesn't answer a window request.
    static let windowTimeout: Float = 1

    /// In Finder this is "Move Item Here". Clip takes it there too.
    static let historyShortcut = Shortcut(
        key: kVK_ANSI_V, keyName: "V", modifiers: optionKey | cmdKey)

    /// The history pastes when these keys are up again: the modifiers of `historyShortcut`.
    static let historyModifiers: CGEventFlags = [.maskAlternate, .maskCommand]

    /// Keys in the open history, pressed with `historyModifiers`. macOS keeps some of these for itself:
    /// Tab (switch apps), Esc (Force Quit), D (show or hide the Dock) and Space (search in Finder).
    /// All are on the left side, for the hand that holds the modifiers. X and S do the same in Gmail.
    static let markKey = (key: kVK_ANSI_X, name: "X")
    static let favoriteKey = (key: kVK_ANSI_S, name: "S")
    static let topKey = (key: kVK_ANSI_T, name: "T")
    static let editorKey = (key: kVK_ANSI_E, name: "E")

    static let history = Limits(texts: 40, images: 20, imageBytes: 200_000_000)
    static let longestText = 1_000_000

    /// Seconds between two looks at the clipboard's change counter.
    static let clipboardInterval = 0.5

    /// Seconds between the pastes of a mix of texts and images. The app in front must read the
    /// clipboard in this time, because the next paste replaces it.
    static let pasteInterval = 0.3
}
