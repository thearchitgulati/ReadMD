# ReadMD brand guide

## Positioning

For Mac users who open Markdown files mostly to read them, ReadMD is a free, open-source native reader and editor that keeps files read-only until you choose to edit.

## Tagline

**Read first. Edit when you mean to.**

Short form for tight spaces: *Read first.*

## Voice

Plain, calm and exact. Short sentences, everyday words, the reader addressed as "you".

| Do | Don't |
|---|---|
| "Files open read-only." | "Revolutionary protection for your content." |
| State limits plainly: "Not yet notarized by Apple." | Hide limits or bury them in small print. |
| Name the key: "Press ⌘E to edit." | "Simply unlock the editing experience." |
| Claim only what the app does today. | Invent ratings, quotes, user counts or badges. |
| "Works offline, no account." | Make wider privacy or security promises. |

Write the name as **ReadMD**: one word, capital R, M and D.

## Logo

The mark is the app icon: a white paper plate with one blue `#`. Master: `Resources/AppIcon-1024.png`. Web copies: `docs/assets/icon-512.png`, `docs/assets/favicon.png`.

- Use the supplied files as they are. Don't redraw, recolour, rotate, crop, outline or add effects.
- Keep clear space of at least a quarter of the icon's width. The PNG's transparent margin counts toward it.
- Minimum size: 32 px in layouts; use `favicon.png` for tab icons.
- Lockup: icon on the left, "ReadMD" in the display face in Ink, vertically centred.
- On dark backgrounds use the icon alone, on its own white plate.

## Colour

Taken from the icon: its blues, its paper whites, and a navy deep enough for text.

| Token | Hex | Use | Contrast |
|---|---|---|---|
| `ink` | `#081F45` | Headlines, outlines, dark banner | 16.3:1 on white, 14.4:1 on ice |
| `body` | `#3D4C66` | Body text | 8.7:1 on white, 7.7:1 on ice |
| `blue` | `#0A62DC` | Buttons, links, accent word | 5.5:1 with white, 4.9:1 on ice |
| `blue-deep` | `#084AA8` | Hover, small text on ice | 7.3:1 on ice |
| `sky` | `#66B2FF` | Shapes and accents, text only on ink | 7.3:1 on ink; 2.2:1 on white, so never text there |
| `ice` | `#E8F2FF` | Tinted section bands | Background only |
| `paper` | `#F7F7F9` | Neutral surfaces | Background only |
| `mark` | `#FFE27A` | Search highlight, focus ring on ink | 12.7:1 under ink text |
| `butter` | `#FFF6CF` | One warm band per page | 15.0:1 under ink text |
| `white` | `#FFFFFF` | Page and cards | |

Balance: mostly white and ice, ink for structure, blue for action, yellow sparingly.

### Dark palette

The site follows the visitor's system or browser setting (`prefers-color-scheme`). There is no toggle. Dark is built from the same navy and blues, not an inversion of the light page.

| Role | Light | Dark | Dark contrast |
|---|---|---|---|
| Page | `#FFFFFF` | `#0A1426` | Background only |
| Band (ice) | `#E8F2FF` | `#10203F` | Background only |
| Surface (cards, chips, keys) | `#FFFFFF` | `#172846` | Background only |
| Headlines (ink) | `#081F45` | `#EEF4FF` | 13.3:1 on surface |
| Body text | `#3D4C66` | `#BAC8E0` | 8.7:1 on surface |
| Links, accent word, focus | `#0A62DC` | `#66B2FF` | 6.6:1 on surface |
| Link hover | `#084AA8` | `#A8D3FF` | 9.4:1 on surface |
| Outline | `#081F45` | `#46608F` | Decorative |
| Warm band (butter) | `#FFF6CF` | `#2B2614` | 8.9:1 under body text |
| Dark banner | `#081F45` | `#122A57` | 10.9:1 under `#D6E4FB` |

- Filled buttons stay `#0A62DC` with white text in both schemes.
- Screenshots swap to the dark-appearance captures (`*-dark.png`, same size as the light ones) with `<picture>`.
- The app icon keeps its own white plate. The GitHub mark takes the ink colour.

## Type

System fonts only; nothing is downloaded.

- **Display:** `"Avenir Next Condensed", "SF Pro Display", -apple-system, "Roboto Condensed", "Arial Narrow", sans-serif`, weight 800, uppercase, line height 0.9 to 1. Headlines and step numbers.
- **Text:** `-apple-system, BlinkMacSystemFont, "SF Pro Text", "Segoe UI", Roboto, Helvetica, Arial, sans-serif`, 17 px, line height 1.6, sentence case.
- **Mono:** `ui-monospace, "SF Mono", Menlo, Consolas, monospace`. Markdown syntax and commands.

## Shape and motif

- **The hash.** `#` is how a Markdown heading starts. Use it as a small text prefix in labels; don't build new logo-like marks from it.
- **Ink blot.** One soft, irregular blob in a sky-to-blue gradient sits behind the product visual. One per view.
- **Syntax tags.** Small tilted chips showing real Markdown (`# Heading`, `**bold**`, `> quote`), with an ink outline and a hard offset shadow. Decorative, hidden on small screens.
- **Rounded paper.** Cards use a 1.5 px ink outline and 22 px corners; bands use 32 px; buttons are pills.
- **Product visuals** are real screenshots of the app showing a demo document (`docs/assets/shots/`, 1800 px wide, transparent shadow margin, each with a `-dark` twin). Don't edit the PNGs or mock up the interface.
- On narrow screens, crop with CSS to a readable detail instead of shrinking the whole window. Lazy-load images below the fold and give each meaningful alt text.
- Caption honestly, for example "ReadMD with a demo document."

## Attribution

The site footer carries the copyright line (© 2026 Archit Gulati. Released under the MIT License.) and carries the notice that ReadMD is independent and not affiliated with, endorsed by or sponsored by Apple Inc.
