<p align="center">
  <img src="docs/icon.png" width="128" alt="Clip icon: a clipboard with a numbered list">
</p>

<h1 align="center">Clip</h1>

<p align="center">
  Paste several texts and screenshots at once, and move windows with the keyboard.<br>
  A small, free menu bar app for macOS.
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/history-dark.png">
    <img src="docs/history-light.png" width="780" alt="The Clip history: a list of copied texts and images with three of them marked, and a large preview of a screenshot">
  </picture>
</p>

- **History:** the last 40 texts and 20 images you copied, with a large preview.
- **Several at once:** mark texts and screenshots, then paste them all in order, for example into a
  coding assistant in the terminal.
- **Favorites:** keep the texts and images you use often, also after a restart.
- **Windows:** maximize, center, or move a window to another display.

## Install

You need macOS 26 or later. Clip is tested on macOS 27 with Apple silicon.

1. Install Apple's Command Line Tools, if you don't have them:

   ```sh
   xcode-select --install
   ```

2. Download, build and start Clip:

   ```sh
   git clone https://github.com/dmh/clip.git
   cd clip
   make install
   ```

3. Click the Clip icon in the menu bar, then "Allow Accessibility…", and turn on Clip.
4. Quit other apps that use the same shortcuts, such as Rectangle.

To update, run `git pull && make install`, then do step 3 again.

## Paste from the history

Hold <kbd>Option</kbd> <kbd>Command</kbd> and press <kbd>V</kbd>. Keep the two keys down while you choose.

| Key | Action |
|---|---|
| Release the keys | Paste |
| <kbd>V</kbd> or <kbd>↓</kbd> | Next row |
| <kbd>↑</kbd> | Previous row |
| <kbd>→</kbd> | Mark the row, to paste several at once |
| <kbd>←</kbd> | Remove the mark |
| <kbd>S</kbd> | Add the row to the favorites, or remove it |
| <kbd>F</kbd> | Show the favorites, or go back to the history |
| <kbd>←</kbd> or <kbd>→</kbd> in the favorites | Move the row up or down |
| <kbd>C</kbd> | Close without pasting |

The yellow numbers show the paste order: the oldest copy comes first.

To copy a screenshot, press <kbd>Control</kbd> <kbd>Shift</kbd> <kbd>Command</kbd> <kbd>4</kbd> and select an
area.

## Move windows

<p align="center">
  <img src="docs/windows.svg" width="780" alt="Maximize, center two thirds, and move to the next display">
</p>

| Shortcut | Action |
|---|---|
| <kbd>Control</kbd> <kbd>Option</kbd> <kbd>↑</kbd> | Maximize |
| <kbd>Control</kbd> <kbd>Option</kbd> <kbd>↓</kbd> | Center two thirds |
| <kbd>Control</kbd> <kbd>Option</kbd> <kbd>←</kbd> | Move to the previous display |
| <kbd>Control</kbd> <kbd>Option</kbd> <kbd>→</kbd> | Move to the next display |

## Menu

| Item | Action |
|---|---|
| Pause History | Stop saving copies |
| Clear History | Remove all saved copies |
| Start at Login | Start Clip when you log in. `make install` turns it on |

## Privacy

- Clip never connects to the internet.
- The history is only in memory. It is gone when Clip quits.
- When you paste several images, Clip saves them as files in a private temporary folder until it quits.
- Clip skips passwords that your password manager marks as secret. Some don't, so use "Pause History" before
  you copy one.

## Change it

The shortcuts and limits are in [`Config.swift`](Sources/Clip/Config.swift). After a change, run
`make install`.

| Command | Action |
|---|---|
| `make install` | Build, copy to `~/Applications` and start |
| `make run` | Build and start without installing |
| `make test` | Run the tests |
| `make preview` | Draw the pictures in this README again |
| `make icon` | Build the app icon from `Resources/AppIcon.svg` |
| `make log` | Show what Clip did in the last 15 minutes |

## Remove it

Turn off "Start at Login" in the menu, quit Clip, and delete `~/Applications/Clip.app`.

## Thanks

Clip is inspired by [Flycut](https://github.com/TermiT/Flycut) and
[Rectangle](https://github.com/rxhanson/Rectangle).

## License

[MIT](LICENSE)
