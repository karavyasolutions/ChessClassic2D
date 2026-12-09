# Phase 4 Report – Gameplay Features

Date: 2026-12-09 · Status: **Complete** (your check on a phone is pending, see "How to test")

Goal (chess.md §13): a complete gameplay experience.

## Scope change (your request, 2026-12-09)

Undo, saved games and puzzles are removed from the app, the requirements (`chess.md`) and the plan (`docs/IMPLEMENTATION_PLAN.md`).

| Removed | What changed |
|---|---|
| **Undo** | No Undo button at any level. The control row is now **Draw · Hint · Resign** |
| **Saved games** | Home has no Saved Games button and no Continue button. The game menu has no Save Game. There is no database: only settings are stored. Leaving a game ends it, and the "Leave game?" dialog says so |
| **Puzzles** | Home has no Puzzles button; How to Play no longer links to puzzles |

**Home now has four options:** Play Computer, Two Players, How to Play, Settings.

**Review stays.** It is now reached only from the Result screen, for the game that just finished.

**The plan is one phase shorter:**
- Phase 5 is Review & learning: the Review screen plus How to Play demos. The old Phases 5 and 6 are merged.
- Phase 6 is Polish.
- Phase 7 is Release.

The privacy-policy reminder moves to Phase 7, and the privacy text now says that only settings are stored.

## Features completed

| # | chess.md task | Result |
|---|---|---|
| 1 | Hint | Shows a good move on the board in blue and names it below the board ("Hint: Nf3"). Unlimited on Beginner and Easy, 3 per game on Medium (button shows "Hint (2)"), none on Hard or in Two Players (button hidden). The hint disappears when you move |
| 2 | Resign | Asks for confirmation (unless "Confirm resign" is off in Settings). Against the computer you resign; in Two Players the side to move resigns. Works even while the computer is thinking |
| 3 | Draw agreement | **Against the computer:** it judges the position (details below) and accepts or declines. **Two Players:** the side to move offers, and the other player taps Accept or Decline |
| 4 | Promotion UI | Done in Phase 2; unchanged |
| 5 | Game menu | The ⏸ button opens a full-screen MENU (PDF screen 9): **Resume**, **Sound: On/Off**, **Home**. Android Back also resumes |
| 6 | Pause and resume | The menu stops both clocks, the computer's thinking and the game timer. Time spent in the menu is not counted. Backgrounding the app while the menu is open doesn't restart the clocks on return |
| 7 | Result screen | PDF screen 10: title (CHECKMATE, STALEMATE, DRAW, TIME OUT, RESIGNED, DRAW AGREED), "You won!" / "You lost" / "Black wins!", a one-line reason, a small board with the final position, "38 moves \| 12:40", and **Review Game**, **Rematch**, **Home** |
| 8 | Rematch | Same settings, fresh board. If you had picked **Random** colour, it is drawn again |
| 9 | Game completion | Every ending leads to the Result screen: checkmate, stalemate, repetition, fifty-move rule, insufficient material, timeout, resignation and agreement. The final position stays visible for about 2 seconds first |

### How the computer answers a draw offer

- It thinks briefly about the position, for under a second, and accepts if:
  - it is clearly worse (by 1.5 pawns or more), **or**
  - the position is about level (it is no more than ¼ pawn ahead) **and** at least 20 moves have been played.
- Otherwise it declines: "The computer declines the draw. Play on!"
- After a refusal, you can offer again after 3 more moves each, so the offer can't be repeated on every move.

### Game duration

Measured like the clocks, from timestamps. Time in the menu or with the app in the background doesn't count.

## Decisions made in this phase (please confirm)

1. **Rematch keeps your colour** unless you chose Random, in which case it is drawn again. Some apps swap colours on a rematch instead.
2. **Draw acceptance rule** as described above (accept when worse, or when level after 20 moves).
3. **Hint strength:** hints come from a solid search (about Medium-plus strength), not from the level you are playing.
4. **The game ends straight on the Result screen** after a ~2 s look at the final position. The earlier "View board" option is replaced by the small board on the Result screen; Phase 5's Review lets you step through every move.
5. **Back on the Result screen goes Home.** The game is over and not saved, so there is nothing to go back to.
6. **Still open from Phase 2:** draws by repetition and the fifty-move rule are automatic; no "Claim draw" button. Tell me if you want one.

## Screens

| Screen (PDF) | Change |
|---|---|
| 2 Home | Four options; no Continue, Puzzles or Saved Games |
| 4 Game Board | Draw · Hint · Resign; hint highlight; working ⏸ menu button; short notices below the board |
| 9 Game Menu | New: Resume, Sound, Home (no Save Game) |
| 10 Result | New, replaces the Phase 2 bottom sheet |
| 11 Review | Still a "Coming soon – Phase 5" page, opened from Result |
| 12 Puzzles, 13 Saved Games | Removed |

## Dependencies added

None.

## Files

- **Created:**
  - `lib/chess/clock/play_timer.dart` (game duration)
  - `lib/features/game/widgets/game_menu.dart`
  - `lib/features/result/game_result.dart` (finished-game data and texts)
  - `lib/features/result/screens/result_screen.dart`
  - Tests: `test/unit/game_result_test.dart`
- **Modified:**
  - `lib/features/game/controller/game_controller.dart`: hints, resign, draw offers, menu pause, duration
  - `lib/features/game/controller/game_state.dart`: hint and draw-offer state, which buttons are allowed
  - `lib/features/game/screens/game_screen.dart`: controls, menu, result hand-off, Back handling
  - `lib/chess/rules/{chess_rules,bishop_rules}.dart`: `sanOf` to name a hint without playing it
  - `lib/core/constants/game_options.dart`: undo flag removed; `colorChoice` and `rematch()` added
  - `lib/core/navigation/{routes,app_router}.dart`: Result route; Puzzles and Saved Games routes removed
  - `lib/features/new_game/screens/new_game_screen.dart`: remembers the colour choice for rematches
  - Scope-change edits in Home, How to Play, Splash startup, the privacy text, button-colour comments and `pubspec.yaml`
  - `chess.md`, `docs/IMPLEMENTATION_PLAN.md`
- **Deleted:**
  - `lib/features/home/providers/unfinished_game_provider.dart`
  - The clock's save/restore code, which only saved games needed

## Testing performed

- `flutter analyze`: no issues.
- `flutter test`: **214 tests pass** (174 before; 4 removed with the dropped features; 44 new).
- Android `flutter build apk --debug` and `flutter build web` both succeed.

| Suite | New tests | What it covers |
|---|---|---|
| Controller | 20 | Hints (SAN, counting, Medium limit of 3, unlimited/none per level, not on the computer's turn, cancelled by a move, bad engine hint ignored); resign (vs computer, even while it thinks; two players; locks the board); draws (two-player agreement, the acceptance rule, accept when losing, refusal + 3-move wait, board locked while deciding, pause cancels); menu and background pauses lifted separately; duration excludes pauses; restart clears everything |
| Result texts and rematch | 7 | Title, headline and reason for every ending, from your side and in Two Players; move count; duration format; rematch keeps options and re-draws Random |
| Game screen | 17 | No Undo; Draw/Hint/Resign per level; hint highlight and text; resign confirm and cancel; resign without confirmation; two-player draw decline/accept; computer declines/accepts; menu pauses clocks, Sound toggle saved, Resume; Back closes menu; menu Home asks first; Result screen content, mini board, Review, Rematch, Back after rematch goes Home (not out of the app); Result Home and Back; Result screen and menu fit on small phone, phone and tablet |

**Exit criterion "every game-ending path reachable and tested":**
- Checkmate, timeout, resignation and agreement are tested through the screen.
- Stalemate, repetition, fifty-move rule and insufficient material are tested in the rules suite (Phase 2), and all their Result texts are tested here.

## Issues found → resolved

- **A notice covered the buttons.** "White declined the draw" first appeared as a pop-up bar at the bottom, over Draw/Hint/Resign. A test caught it. These notices now appear in the line under the board until the next move.
- **Back after a rematch could close the app.** The rematch game is the only screen in the stack, so Back on the game screen now always goes Home instead.
- **After a resignation the status read "DRAW".** It now says RESIGNED (and DRAW AGREED for agreements).

## Known limitations

- Games are not kept. If Android closes the app while it is in the background, the game in progress is lost. This follows from the scope change.
- The Sound switch is stored, but there are no sounds yet (Phase 6).
- **I did not test in Chrome this phase.** Starting a background web server for Chrome screenshots was blocked by the permission settings, so all checks are automated tests plus the Android build. Please check the new screens on your phone.

## Next phase

**Phase 5 – Review & learning:**
- Review screen for the finished game: << < > >>, move number and notation, every position checked against the game.
- How to Play with animated demonstrations of each piece.

## How to test (on your phone)

```bash
adb connect 192.168.1.14:<port>   # port from the phone's Wireless debugging page
flutter run
```

1. **Home:** only Play Computer, Two Players, How to Play and Settings.
2. **Play Computer → Medium.** The buttons read **Draw · Hint (3) · Resign**; there is no Undo.
   - Tap Hint. Two squares turn blue and "Hint: …" appears under the board. The button becomes "Hint (2)".
   - Make a move: the hint disappears.
3. **Hard:** no Hint button. **Beginner:** "Hint" with no count (unlimited).
4. **Draw against the computer:** at the start, tap Draw. It declines and Draw stays grey for 3 moves.
5. **Resign:** tap Resign, then Cancel: nothing happens. Tap Resign, then Resign: after ~2 s the Result screen shows "RESIGNED · You lost · You resigned."
6. **Result screen:** small board, "N moves | m:ss".
   - Review Game: a "Coming soon" page; Back returns to Result.
   - Rematch: a new game with the same settings.
   - Back from that new game: Home.
7. **Game menu with a clock (5 min):** tap ⏸. MENU appears and the clocks stop; wait 10 s.
   - Toggle Sound (it should stick when you reopen the menu or check Settings).
   - Resume: the clocks didn't lose the 10 s.
   - Open the menu again and press the phone's Back: the game resumes.
8. **Menu → Home** after a move: "Leave game?" appears. Cancel returns to the game; Leave goes Home.
9. **Two Players:** no Hint button.
   - Draw → the other side declines: "… declined the draw" appears under the board.
   - Draw → Accept: DRAW AGREED, then Result: "Both players agreed to a draw."
10. **Checkmate** (f3, e5, g4, Qh4#): the final position shows for ~2 s, then CHECKMATE · Black wins!
