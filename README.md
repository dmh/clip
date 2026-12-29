<p align="center">
  <img src="docs/icon.png" width="110" alt="Clip icon: a clipboard with a numbered list">
</p>

<h1 align="center">Clip</h1>

<p align="center">
  Paste several texts and screenshots at once.<br>
  A small, free clipboard history in the macOS menu bar. What you copy stays on your Mac.
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/history-dark.png">
    <img src="docs/history-light.png" width="780" alt="The Clip history: a list of copied texts and images, three of them marked, and a large preview of a web page">
  </picture>
</p>

## Privacy and security

A clipboard app sees everything you copy. **Clip never sends it anywhere:** no account, no tracking, no ads.

| What | In short | Details |
|---|---|---|
| **History** | Only in memory | The last 40 texts and 20 images. They are gone when Clip quits or when you choose "Clear History". If you paste several images at once, they are also in a private temporary folder until Clip quits. |
| **Favorites** | Saved on your Mac | In a folder that only your Mac user can open. It isn't encrypted, so don't add passwords. |
| **Passwords** | Skipped | Clip skips a copy that your password manager marks as secret. If yours doesn't do that, choose "Pause History" before you copy a password. |
| **Internet** | Only for updates | Clip connects only when you choose "Check for Updates…". GitHub then sees your IP address and your versions of Clip and macOS. |
| **Other apps** | Only the ones you choose | Clip can paste there, and move windows if you turn that on. It doesn't record what you type. Before macOS 27.3, you can only allow all apps at once. |
| **Updates** | Only from the author | Clip refuses an update without the author's signature, even if somebody steals this GitHub account. Other programs can't put their code into Clip. |

## Install

You need a Mac with Apple silicon and macOS 26 or later. Clip is tested on macOS 27.

1. Paste this line in Terminal and press Return. It installs and starts Clip, and turns on "Start at Login":

   ```sh
   curl -fsSL https://raw.githubusercontent.com/dmh/clip/main/install.sh | sh
   ```

2. Follow the steps in this window. On macOS 27.2 or earlier, macOS asks instead: turn on Clip in System Settings.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/allow-dark.png">
    <img src="docs/allow-light.png" width="380" alt="The steps for the permission: open System Settings, add Clip to the list, choose the apps, and set each app to Always">
  </picture>
</p>

## Paste

Hold <kbd>Option</kbd> <kbd>Command</kbd> and press <kbd>V</kbd>. Keep the two keys down while you choose, and
release them to paste.

| Key | Action |
|---|---|
| <kbd>V</kbd> or <kbd>↓</kbd>, <kbd>↑</kbd> | Next row, previous row |
| <kbd>→</kbd>, <kbd>←</kbd> | Show the favorites, go back to the history |
| <kbd>F</kbd> | Mark the row to paste several at once, or remove the mark |
| <kbd>S</kbd> | Add the row to the favorites, or remove it |
| <kbd>F</kbd> in the favorites | Move the row to the top |
| <kbd>C</kbd> | Close without pasting |

The yellow numbers show the paste order: the first row you mark comes first. To copy a screenshot, press
<kbd>Control</kbd> <kbd>Shift</kbd> <kbd>Command</kbd> <kbd>4</kbd> and select an area.

Favorites stay after a restart, and new copies don't push them out:

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/favorites-dark.png">
    <img src="docs/favorites-light.png" width="560" alt="The favorites: texts and an image with a star, and a large preview of a text with several lines">
  </picture>
</p>

## Menu and updates

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/menu-dark.png">
    <img src="docs/menu-light.png" width="330" align="middle" alt="The menu of the Clip icon in the menu bar">
  </picture>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/update-dark.png">
    <img src="docs/update-light.png" width="470" align="middle" alt="The update window: the new version, a list of what changed, and the buttons Later and Update">
  </picture>
</p>

- **Allow Clip to Control Apps…** adds more apps where Clip can paste.
- **Pause History** saves no copies until you choose it again. The icon is gray then.
- **Check for Updates…** shows what changed since your version, and you decide. Clip never updates by itself. All
  changes are in the [changelog](CHANGELOG.md).

## Move windows

Clip can also move windows. This is off at first: choose "Window Shortcuts" in the menu, and quit other window apps
such as Rectangle.

<p align="center">
  <img src="docs/windows.svg" width="620" alt="Maximize, center two thirds, and move to the next display">
</p>

| Shortcut | Action |
|---|---|
| <kbd>Control</kbd> <kbd>Option</kbd> <kbd>↑</kbd> | Maximize |
| <kbd>Control</kbd> <kbd>Option</kbd> <kbd>↓</kbd> | Center two thirds |
| <kbd>Control</kbd> <kbd>Option</kbd> <kbd>←</kbd> or <kbd>→</kbd> | Move to the previous or the next display |

## Remove it

Turn off "Start at Login" in the menu, quit Clip, and delete `~/Applications/Clip.app`. To remove your favorites
too, delete `~/Library/Application Support/io.github.dmh.clip`.

---

Inspired by [Flycut](https://github.com/TermiT/Flycut) and [Rectangle](https://github.com/rxhanson/Rectangle).
License: [MIT](LICENSE)
