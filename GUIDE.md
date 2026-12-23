# ReadMD user guide

ReadMD opens Markdown (`.md`) files on your Mac as clean, readable pages, and lets you edit them when you want to.

**You need:** a Mac with Apple Silicon (M1 or later) and macOS 26 or newer. Check in  ▸ About This Mac.

## 1. Install

1. Download the `.dmg` from the [latest release](https://github.com/thearchitgulati/ReadMD/releases/latest).
2. Open it and drag **ReadMD** onto **Applications**.

## 2. Open it the first time

ReadMD is not yet notarized by Apple, so macOS blocks the first launch. You only do this once.

1. Open ReadMD from Applications. A warning appears. Close it (do not move the app to the Bin).
2. Open **System Settings ▸ Privacy & Security**.
3. Scroll to **Security** and click **Open Anyway** next to the message about ReadMD.
4. Confirm, and enter your password if asked.

Prefer Terminal? This does the same thing:

```bash
xattr -dr com.apple.quarantine /Applications/ReadMD.app
```

Only do this for apps you trust. ReadMD's full source is in this repository, so you can also [build it yourself](README.md#build-from-source).

## 3. Make it your default for .md files

Click **Make Default** when ReadMD asks. Or do it yourself: select any `.md` file in Finder, press ⌘I, choose ReadMD under **Open with**, then click **Change All**.

## 4. Read

Files you open are **read-only**, so you can't change them by accident.

| To | Do this |
|---|---|
| See the list of headings | Sidebar button, or ⌃⌘S. Click a heading to jump to it |
| Zoom | ⌘= in, ⌘− out, ⌘0 actual size |
| Search | ⌘F, type, press Return for the next match |
| See word count and reading time | Click **ⓘ** |
| Send the text to someone | Click **Share** |
| Full screen | Green button, or ⌃⌘F |

> ⌘F needs version 1.0.3 or later. In 1.0.1 and 1.0.2, click the search field instead.

## 5. Edit

1. Click **Edit** in the bar at the top, or press ⌘E.
2. Choose a view from the view menu: **Source** (text only), **Split** (text and preview, scrolling together) or **Preview**.
3. Save with ⌘S. A dot in the red close button means there are unsaved changes.

If you close with unsaved changes, ReadMD asks: **Save**, **Revert Changes** or **Cancel**.

**New document:** ⌘N. It is editable straight away, and ReadMD asks where to keep it when you close.

## What Markdown works

Headings, bold, italic, strikethrough, links, lists, task lists, quotes, code blocks, tables and horizontal lines.

## Known limits

- Images are shown as a placeholder, not drawn.
- HTML inside a document is shown as text.
- Once you click Edit, the document stays editable until you close it.
- There is no export and no automatic update.

## Update or remove

- **Update:** download the newest `.dmg` and drag it to Applications, replacing the old copy.
- **Remove:** quit ReadMD and drag it from Applications to the Bin.

## Problems?

| What you see | What to do |
|---|---|
| "Apple could not verify ReadMD…" | Follow step 2 above |
| "You can't use this version of the application" | Your Mac or macOS is older than required |
| `.md` files still open in another app | Follow step 3 above |
| A file won't open | It may not be a text file |

Anything else: [open an issue](https://github.com/thearchitgulati/ReadMD/issues) with your macOS version, what you did, and what happened. Please don't attach private documents.
