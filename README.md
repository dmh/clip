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

You need a Mac with Apple silicon and macOS 26 or later. Clip is tested on macOS 27.

1. Paste this line in Terminal and press Return. It installs Clip in `~/Applications` and starts it:

   ```sh
   curl -fsSL https://raw.githubusercontent.com/dmh/clip/main/install.sh | sh
   ```

2. Follow the steps in the window that Clip opens. On macOS 27.2 or earlier, turn on Clip in System Settings.
3. If you use another window app, such as Rectangle, quit it or turn off "Window Shortcuts" in the Clip menu.

To update, choose "Check for Updates…" in the Clip menu.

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
| Allow Clip to Control Apps… | Choose the apps where Clip can paste and move windows |
| Pause History | Stop saving copies |
| Clear History | Remove all saved copies |
| Window Shortcuts | Turn the shortcuts that move windows on or off |
| Start at Login | Start Clip when you log in. It is on after the installation |
| How Clip Works | Show all keys in a window |
| Check for Updates… | Look for a new version, and install it |

## Privacy

- Clip connects to the internet only when you choose "Check for Updates…".
- The history is only in memory. It is gone when Clip quits.
- Favorites are saved on your Mac, in `~/Library/Application Support/io.github.dmh.clip`. They are not
  encrypted, so don't add passwords.
- When you paste several images, Clip saves them as files in a private temporary folder until it quits.
- Clip skips passwords that your password manager marks as secret. Some don't, so use "Pause History" before
  you copy one.

## Change it

1. Install Apple's Command Line Tools, if you don't have them: `xcode-select --install`
2. Get the code: `git clone https://github.com/dmh/clip.git && cd clip`
3. Change it. The shortcuts and limits are in [`Config.swift`](Sources/Clip/Config.swift).
4. Start your version, Clip Dev: `make dev CERT=-`

| Command | Action |
|---|---|
| `make dev` | Build and start Clip Dev, the same app with an orange icon, its own settings and no "Check for Updates…". Clip quits |
| `make dev CERT=-` | The same, without the author's signing certificate `dmh apps` |
| `make test` | Run the tests |
| `make dist` | Build `dist/Clip.zip`, the download of a release |
| `sh install.sh dist/Clip.zip` | Install this file in place of the released Clip, to try it before the release |
| `make preview` | Draw the pictures in this README again |
| `make icon` | Build the app icon from `Resources/AppIcon.svg` |
| `make log` | Show what Clip and Clip Dev did in the last 15 minutes |

## Remove it

Turn off "Start at Login" in the menu, quit Clip, and delete `~/Applications/Clip.app`. To remove your
favorites too, delete `~/Library/Application Support/io.github.dmh.clip`.

## Thanks

Clip is inspired by [Flycut](https://github.com/TermiT/Flycut) and
[Rectangle](https://github.com/rxhanson/Rectangle).

## License

[MIT](LICENSE)
