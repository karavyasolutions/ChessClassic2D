# Board Themes Report – Textured Boards and Staunton Pieces

Date: 2026-12-09 · Status: **Complete** (your check on a phone is pending, see "How to test")

**Your request:** add material themes such as wood, not only flat colours, along with a matching piece set. You chose my recommendation: Walnut, Marble, Tournament and Midnight Glass, plus a new shaded piece set.

Screenshots: [`themes/themes_1.png`](themes/themes_1.png) shows Neon, Ocean, Mint and Midnight. [`themes/themes_2.png`](themes/themes_2.png) shows Walnut, Marble, Tournament and Classic. [`themes/settings.png`](themes/settings.png) shows the Settings picker.

## What's new

| Theme | Board | Frame | Pieces |
|---|---|---|---|
| **Walnut** | Light maple and dark walnut squares with straight grain. Each square is cut from a different part of the plank, with a thin inlay line | Thick walnut frame with the coordinates (a–h, 1–8) printed on it, engraved-looking | Staunton |
| **Marble** | White marble and deep-green marble tiles with long veins and a faint polish sheen | Green marble frame with coordinates | Staunton |
| **Tournament** | Green and buff vinyl with a fine surface grain, like a club board | None (rounded edge) | Staunton |
| **Midnight** (Midnight Glass) | Dark frosted-glass tiles lit from the top left, with a cyan edge light | None; cyan glow | Classic (its light outlines suit the dark glass) |

- **Staunton piece set (new, 12 pieces).** A turned-wood look:
  - a two-tier base with a shadow, collars on every piece and a detailed knight;
  - a cylindrical shade on each piece, boxwood for White and ebony for Black;
  - Black pieces keep a light rim so they stand out on dark squares.
- **Pieces follow the theme automatically.** The pieces in the promotion picker and the captured pieces beside each player now match the board.
- **Highlights are tuned per theme**, so the last move, selected square, legal-move dots, hint and check are readable on each surface. For example, Midnight uses cyan dots, and the wood and marble boards use dark dots.
- **Settings** shows all eight themes in two rows of four. The textured themes are previewed with their real texture, and long names shrink to fit.
- Neon, Ocean, Mint and Classic are unchanged. **Neon stays the default.**

## How it's built

- **Textures.** `tool/generate_board_textures.py` synthesises each board from seeded noise (wood grain, marble veins, vinyl grain, frosted glass).
  - The output is the same on every run, and there is nothing third-party to license.
  - Each board is one 1024 × 1024 JPEG. Frames are separate images.
- **Pieces.** `tool/generate_pieces.py` now writes both sets. The Classic pieces are byte-for-byte unchanged.
- **Board widget.**
  - It draws the texture under the highlights. Because the checker pattern looks the same after a half turn, a flipped board uses the same image.
  - The flat colours show for a moment while an image loads, so there is never a blank board.
  - Wide frames (wood, marble) carry the coordinates. On other boards the coordinates stay inside the squares.
- **Startup.**
  - The splash screen preloads the selected board's images and pieces.
  - The other piece set loads in the background, so switching themes doesn't make pieces pop in.
- **I changed one thing from my suggestion.** I suggested drawing Midnight Glass in code. I generated it as an image like the others instead: it's simpler, looks the same, and costs nothing at run time.
- **Size.** About 380 KB of images and 24 small SVGs. The release APK grew from 53.5 MB to 54.3 MB.

## Tests

- `flutter analyze`: no issues.
- `flutter test`: **266 tests pass**. 14 are new:
  - **Theme data:** ids are unique; unknown ids fall back to Neon; the right themes are textured and framed; wood, marble and tournament use Staunton.
  - **Assets:** every board image exists, is bundled, is a 1024 × 1024 square and stays under 400 KB; both piece sets have all 12 pieces.
  - **Game screen:** choosing Walnut during a game switches the board to the wooden texture, the pieces to Staunton, and the captured pieces to match.
  - **Sizes:** every one of the eight themes draws without errors at 120 px and 360 px, both ways up.
- `flutter build apk --release` and `flutter build web --release` both build.

## How to test

1. Open Settings, choose **Walnut** and start a game. You should see the wooden board, the frame coordinates and the shaded pieces.
2. Promote a pawn, or capture a piece, and check that the pieces match the board.
3. Play as Black and check that the frame coordinates flip.
4. Try Marble, Tournament and Midnight, then go back to Neon.

## Possible next steps (not done)

- More themes from the earlier list, such as Slate, Galaxy and Paper Sketch, or seasonal boards.
- A separate "Piece style" setting, if you'd like to mix any board with any piece set.

## Update (same day): flat themes removed

At your request, **Neon, Ocean, Mint and Classic were removed**.

- Settings now offers four boards in one row: **Walnut (the new default)**, Marble, Tournament and Midnight.
- Phones that had stored one of the removed themes switch to Walnut automatically.
- The board art on the splash screen and Home now follows the chosen theme.
- The Classic piece set stays, because Midnight uses it.
- Tests updated: **262 tests pass**. The per-theme drawing test now runs for the four remaining themes, and a new check covers the removed theme ids.
