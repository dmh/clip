<p align="center">
  <img src="docs/icon.png" width="110" alt="Clip icon: a black notebook with four colored page markers">
</p>

<h1 align="center">Clip</h1>

<p align="center">
  <b>The most intuitive clipboard manager for Mac.</b><br>
  Clip remembers what you copy, so you can paste it again later. It is free and open source.
</p>

**Easy to use.** You only need the keyboard:

1. Copy with <kbd>Command</kbd> <kbd>C</kbd>, as always.
2. Hold <kbd>Option</kbd> <kbd>Command</kbd> and press <kbd>V</kbd>. Your clipboard history opens on top of all apps.
3. Choose with the arrow keys, then release <kbd>Option</kbd> <kbd>Command</kbd>. Clip pastes into the app you are in.

**Secure and private.** What you copy stays on your Mac. There is no account, no tracking and no ads.

**Made to work with AI.** Clip keeps your screenshots too. Paste several of them into an AI chat at once, together
with your question.

**Favorites.** Keep the texts and images that you use often. They stay after a restart, and new copies don't push
them out.

**Saved prompts.** Write a prompt once, and paste it whenever you need it.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/history-dark.png">
    <img src="docs/history-light.png" width="780" alt="The Clip history: a list of copied texts and screenshots, three of them marked with yellow numbers, and a large preview of the selected screenshot">
  </picture>
</p>

## Privacy and security

### What Clip keeps

| What | Where | Until |
|---|---|---|
| **History:** the last 40 texts and 20 images | In memory (RAM). Images that you paste together are also in a temporary folder. | You quit Clip or choose **Clear History** in the menu |
| **Favorites and prompts** | In files on your Mac. They aren't encrypted, so don't add passwords. | You remove them |

### What Clip never does

- **Save passwords** that your password manager marks as secret. Before you copy any other password, choose
  **Pause History** in the menu.
- **Record what you type** in other apps.
- **Paste into apps that you didn't choose.** On macOS 27.2 or earlier, you can only allow all apps at once.
- **Go online by itself.** It does so only when you check for updates. GitHub then sees your IP address and your
  versions of Clip and macOS.
- **Install an update without the author's signature,** even if somebody steals this GitHub account.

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

## Keys

These keys work in the open history, while you hold <kbd>Option</kbd> <kbd>Command</kbd>:

| Key | Action |
|---|---|
| <kbd>V</kbd> or <kbd>↓</kbd>, <kbd>↑</kbd> | Next row, previous row |
| <kbd>→</kbd>, <kbd>←</kbd> | Next list, previous list: the history, the favorites and the prompts |
| <kbd>X</kbd> in the history | Mark the row to paste several at once, or remove the mark |
| <kbd>S</kbd> in the history or the favorites | Add the row to the favorites, or remove it |
| <kbd>T</kbd> in the favorites | Move the row to the top |
| <kbd>E</kbd> in the prompts | Open the editor |
| <kbd>E</kbd> in the history | Make a prompt from the text |
| <kbd>C</kbd> | Close without pasting |

The favorites look like this:

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/favorites-dark.png">
    <img src="docs/favorites-light.png" width="560" alt="The favorites: texts and an image with a star, and a large preview of a text with several lines">
  </picture>
</p>

## Prompts

1. Open the history and press <kbd>←</kbd> once to show your prompts.
2. Press <kbd>E</kbd> to open the editor, and release the keys. There you write, change and delete prompts.
3. Press <kbd>Esc</kbd> to save and close the editor. Until then, it stays on top of your other apps.

To paste a prompt, show your prompts again, select one and release the keys, as in the history. To make a prompt from
a text that you copied, press <kbd>E</kbd> on it in the history.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/prompts-dark.png">
    <img src="docs/prompts-light.png" width="560" alt="The prompts in the history window: a list of titles, and the text of the selected prompt">
  </picture>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/prompts-editor-dark.png">
    <img src="docs/prompts-editor-light.png" width="600" alt="The prompts editor: the list on the left, the title and the text of the selected prompt on the right">
  </picture>
</p>

In the editor, <kbd>Command</kbd> <kbd>N</kbd> starts a new prompt. Drag a prompt to change the order. The trash button
deletes it, and <kbd>Command</kbd> <kbd>Z</kbd> brings it back.

## Paste screenshots into an AI chat

1. Press <kbd>Control</kbd> <kbd>Shift</kbd> <kbd>Command</kbd> <kbd>4</kbd> and select an area to copy a screenshot.
2. Open the history and press <kbd>X</kbd> on each screenshot and text that you want. The yellow numbers show the paste
   order: the first row you mark comes first.
3. Release the keys.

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

- **Prompts Editor** opens the window where you write your prompts.
- **Pause History** saves no copies until you choose it again. The icon is gray then.
- **Allow Clip to Control Apps…** adds more apps where Clip can paste.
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
and prompts too, delete `~/Library/Application Support/io.github.dmh.clip`.

---

Inspired by [Flycut](https://github.com/TermiT/Flycut) and [Rectangle](https://github.com/rxhanson/Rectangle).
License: [MIT](LICENSE)
