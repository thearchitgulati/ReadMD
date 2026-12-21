# ReadMD

A native macOS Markdown reader and editor (SwiftUI, Apple Silicon, Liquid Glass / macOS 26).

- Opens `.md` files read-only with an "Edit" bar (like Word's protected view); new documents are editable.
- Source / Split / Preview views with synced scrolling, outline sidebar, zoom, search with highlights.
- Preview-style top bar that collapses into a » menu as the window narrows.

## Build

```bash
./scripts/build-app.sh        # builds dist/ReadMD.app (arm64, ad-hoc signed)
swift test                    # 52 tests
swift scripts/make-icon.swift Resources/AppIcon-1024.png 0   # redraw the icon
```

Requires Swift 6.2+ and the macOS 26 SDK (Command Line Tools are enough; Xcode is not required).

## Sharing

`dist/ReadMD-1.0.1.dmg` is ad-hoc signed, not notarized. Recipients should right-click > Open the first time
(or run `xattr -dr com.apple.quarantine /Applications/ReadMD.app`). Notarizing needs an Apple Developer ID.

## License

MIT. See [LICENSE](LICENSE). Markdown parsing uses [swift-markdown](https://github.com/swiftlang/swift-markdown) (Apache License 2.0).
