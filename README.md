<p align="center"><img src="docs/assets/icon-512.png" alt="ReadMD icon" width="112"></p>

<h1 align="center">ReadMD</h1>

<p align="center">
  Read first. Edit when you mean to.<br>
  A free, open-source Markdown reader and editor, built natively for Mac.
</p>

<p align="center">
  <a href="https://github.com/thearchitgulati/ReadMD/releases/latest"><b>Download ReadMD</b></a> ·
  <a href="https://readmd-snowy.vercel.app">Website</a> ·
  <a href="GUIDE.md">User guide</a> ·
  <a href="https://github.com/thearchitgulati/ReadMD/releases">Release notes</a> ·
  <a href="https://github.com/thearchitgulati/ReadMD/issues">Report a problem</a>
</p>

![ReadMD showing a document read-only, with an outline sidebar and an Edit bar](docs/assets/shots/reading.png)

## Why ReadMD

Double-clicking a `.md` file on a Mac often opens a plain-text editor full of symbols, or a large workspace app. ReadMD opens it as a clean page, and keeps it read-only until you decide to change it.

## Features

| | |
|---|---|
| **Safe by default** | Files open read-only. Click **Edit** or press ⌘E |
| **Three views** | Source, Split and Preview. Split view scrolls both sides together |
| **Long documents** | Outline sidebar, zoom, search with highlights, word count and reading time |
| **No silent overwrites** | Asks to Save, Revert or Cancel before closing unsaved changes |
| **A real Mac app** | Native toolbar, full screen and sharing |
| **Small and private** | About 1 MB, no account, works offline, makes no network requests of its own |

### Read and write side by side

![Split view with Markdown source on the left and the formatted page on the right](docs/assets/shots/split.png)

### Find anything

![Search for the word link, highlighted in both the source and the preview](docs/assets/shots/search.png)

## Install

**Needs:** a Mac with Apple Silicon (M1 or later) and macOS 26 or newer.

1. Download the `.dmg` from the [latest release](https://github.com/thearchitgulati/ReadMD/releases/latest).
2. Open it and drag **ReadMD** into **Applications**.
3. Open ReadMD once. macOS blocks it, because the app is not yet notarized by Apple. Close the warning.
4. Open **System Settings ▸ Privacy & Security**, scroll down and click **Open Anyway**.

Or remove the quarantine flag in Terminal:

```bash
xattr -dr com.apple.quarantine /Applications/ReadMD.app
```

To open every `.md` file with ReadMD, click **Make Default** when the app asks.

## Keyboard shortcuts

| Action | Keys |
|---|---|
| New / Open / Save | ⌘N / ⌘O / ⌘S |
| Edit a document | ⌘E |
| Outline sidebar | ⌃⌘S |
| Search, next match | ⌘F, Return |
| Zoom in / out / actual size | ⌘= / ⌘− / ⌘0 |
| Full screen | ⌃⌘F |

## Supported Markdown

Headings, bold, italic, strikethrough, links, ordered and unordered lists, task lists, quotes, code blocks, tables and horizontal rules.

**Known limits:** images show as a placeholder, HTML shows as text, an edited document stays editable until closed, and there is no export or automatic update.

## Build from source

Requires Swift 6.2+ and the macOS 26 SDK. Command Line Tools are enough; Xcode is not needed.

```bash
git clone https://github.com/thearchitgulati/ReadMD.git
cd ReadMD
./scripts/build-app.sh   # builds dist/ReadMD.app
swift test
```

| Path | What is there |
|---|---|
| `Sources/ReadMD` | The app (SwiftUI and AppKit) |
| `Tests/ReadMDTests` | Automated tests |
| `scripts` | App build and icon drawing |
| `docs` | Website and brand guide |

## Contributing

Bug reports and ideas are welcome in [Issues](https://github.com/thearchitgulati/ReadMD/issues). For a pull request, run `swift test` first and describe what you changed and how you checked it. Please don't attach private documents.

## License

MIT, see [LICENSE](LICENSE). Markdown parsing uses [swift-markdown](https://github.com/swiftlang/swift-markdown) (Apache License 2.0).

---

© 2026 [Archit Gulati](https://github.com/thearchitgulati). Released under the [MIT License](LICENSE).

ReadMD is an independent open-source project. It is not affiliated with, endorsed by or sponsored by Apple Inc. Apple, Mac and macOS are trademarks of Apple Inc.
