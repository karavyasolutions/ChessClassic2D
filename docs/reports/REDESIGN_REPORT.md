# UI Redesign Report – "Neon Pop"

Date: 2026-12-09 · Status: **Complete** (your check on a phone is pending, see "How to test")

**Your request:** the app looked like a retro game. You wanted a funky, modern UI.

The redesign changes only the look. Rules, the engine, clocks, flows and screen contents are unchanged.

Screenshots: [`redesign/screens_1.png`](redesign/screens_1.png) shows Splash, Home, New Game and Game. [`redesign/screens_2.png`](redesign/screens_2.png) shows Menu, Result, Review, How to Play and Settings.

## The new look

| Area | Before (retro) | Now (Neon Pop) |
|---|---|---|
| Background | Navy with stars | Deep ink with soft pink, violet and cyan aurora glows |
| Text | Uppercase labels, plain system font | **Poppins** (bundled, works offline). Labels are no longer uppercase ("Play Computer", "Resume"). Screen titles use a pink → violet → cyan gradient |
| Buttons | Flat pills | Gradient buttons with a soft glow and icons: pink/violet for the main action, sky/indigo for the second, red for leaving, frosted glass for neutral. |
| Cards | Solid panels | Frosted glass: a translucent fill with a thin light outline |
| Accent | Gold | Lime for "active" and "selected" (your clock, your bar, chosen options, current move); pink for hints |
| Home | A list of buttons | Bento layout: two large gradient tiles (Play Computer, Two Players) with subtitles and icons, and two glass tiles (How to Play, Settings). Tiles shrink slightly when pressed. It also shows a tilted board illustration and the tagline "Play. Think. Win." |
| Board | Framed classic purple/cream | Rounded corners with a violet glow and no frame. New default **Neon** theme (lavender/violet) |
| Game screen | – | Glass player bars with gradient avatars. The clock is lime while running and red when time is low. The status is a pill with a glowing dot. Draw, Hint and Resign have icons. The controls sit with the board instead of at the bottom edge |
| Game menu | Opaque panel | The paused game is blurred behind a glass panel |
| Result | Coloured word | A round badge (a trophy for a win, a handshake for a draw, a face for a loss), the outcome in large type, the final board and a "moves \| time" chip |
| Review | Text arrows | Icon buttons. The current move chip is lime |
| Settings | – | **New: board theme picker** with Neon, Ocean, Mint and Classic. The board updates in every screen as soon as you tap a theme, and the choice is remembered |

## Decisions to flag

1. **Poppins is a third-party font.** It goes against "original assets" in the brief.
   - It is under the SIL Open Font License, which allows bundling in a paid or free Play Store app. The licence file ships in `assets/fonts/OFL.txt` and is listed in `ASSETS_LICENSES.md`.
   - Pieces, sounds and all drawing are still original.
   - If you'd rather not use it, I can switch back to the system font in one line.
2. **The visual direction now differs from the PDF mockups**, at your request. Layout and content still follow the PDF. This is recorded in the plan's decision table.
3. **New default board theme (Neon).** The setting is now saved under a new key, `settings.boardThemeId`. That means phones that already have the app installed also switch to Neon, instead of staying on the old "classic" value. The old look is still available as **Classic** in Settings.

## Tests

- `flutter analyze`: no issues.
- `flutter test`: **all 252 tests pass**.
  - Tests that found buttons by uppercase text were updated to the new labels.
  - The Review arrows are now found by key (`review-Next move`, etc.).
  - The Settings test now also selects Ocean and checks that the choice is saved.
- The layout sweep still passes on every screen at small-phone, phone and tablet sizes, and with 130% text, with no overflow.
- `flutter build apk --release` and `flutter build web --release` both build.
- Screenshot tool for design review: run `flutter test tool/screenshots/screenshots_test.dart` and it writes PNGs to `build/screenshots/`.

## How to test

1. Install the APK (`build/app/outputs/flutter-apk/app-release.apk`) and open Home. You should see the gradient tiles.
2. Start a game against the computer and pause it. The board should blur behind the menu.
3. Finish a game and check the Result badge, then open Review.
4. In Settings, try each board theme, then return to a game.

## Next

Phase 7 (release) needs the following from you:

- the final logo and launcher icon;
- the hosted privacy policy URL;
- permission before anything is pushed or uploaded.
