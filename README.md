<p align="center"><img src="docs/assets/icon-512.png" alt="ReadMD icon" width="128"></p>

<h1 align="center">ReadMD</h1>

<p align="center">A free, native Markdown reader and editor for Mac. Read first, edit when you choose.</p>

<p align="center"><a href="https://github.com/thearchitgulati/ReadMD/releases/latest"><b>Download for Mac</b></a> · <a href="https://readmd-snowy.vercel.app">Website</a> · <a href="GUIDE.md">User guide</a></p>

Needs Apple Silicon and macOS 26 or newer.

## What you get

- **Safe by default:** files open read-only until you click **Edit**.
- **Source, Split or Preview**, with both sides scrolling together.
- **Outline, zoom and search** for long documents.
- **Feels like a Mac app:** native toolbar, full screen, share, save prompts.
- **Small and private:** about 1 MB, no account, works offline.

## Get started

1. Download the `.dmg` from [Releases](https://github.com/thearchitgulati/ReadMD/releases/latest) and drag ReadMD to Applications.
2. Open it once. macOS will block it, because it is not yet notarized.
3. Go to **System Settings ▸ Privacy & Security** and click **Open Anyway**.

Full instructions, shortcuts and troubleshooting are in the [user guide](GUIDE.md).

## Build from source

Requires Swift 6.2+ and the macOS 26 SDK. Command Line Tools are enough; Xcode is not needed.

```bash
git clone https://github.com/thearchitgulati/ReadMD.git
cd ReadMD
./scripts/build-app.sh   # builds dist/ReadMD.app
swift test
```

## Contributing

Bug reports and ideas are welcome in [Issues](https://github.com/thearchitgulati/ReadMD/issues). For a pull request, run `swift test` first and describe what you changed and how you checked it.

## License

MIT. See [LICENSE](LICENSE). Markdown parsing uses [swift-markdown](https://github.com/swiftlang/swift-markdown) (Apache License 2.0).
