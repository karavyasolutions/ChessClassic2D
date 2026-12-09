# Phase 5 Report – Game Review and Learning

Date: 2026-12-09 · Status: **Complete** (your check on a phone is pending, see "How to test")

Goal (chess.md §13): players can replay the game they just finished and learn how the pieces move.

## Features completed

| # | chess.md task | Result |
|---|---|---|
| 1 | Game Review screen | PDF screen 11, opened with **Review Game** on the Result screen. Shows "REVIEW", the board, "Move 18  Qd4", the buttons and **Done** |
| 2 | Step through every position | **<<** start, **<** back, **>** forward, **>>** final position. Single steps slide the pieces, both forwards and backwards; jumps redraw at once. Buttons that can't be used are greyed out. A scrollable list of all moves ("1. e4", "e5", …) jumps to any move, and the current move is gold |
| 3 | Move numbers and notation | "Move 1  e4", "Move 1  … e5" (Black's moves get "…"), standard notation including +, # and promotions. Games started from a set-up position count from that position's move number |
| 4 | How to Play with demonstrations | A row of the six pieces to choose from. Below it, a board plays a short demo of the chosen piece on a loop: the piece's possible moves appear as dots, then it moves, including a capture in every demo. The piece's rule is shown underneath. A new **Special rules** section covers check/checkmate, castling, promotion, en passant and draws |

Extras:
- The review highlights the last move and shows a king in check in red, as in the game.
- A **flip** button turns the review board.
- **Accessibility:** if the phone's "Remove animations" setting is on, the demos don't play by themselves; tapping the board steps through them. Tapping the board always shows the next move.

## Decisions made in this phase (please confirm)

1. **The review opens on the final position** (matching the Result screen); **<<** goes to the start. Opening at the start instead is a one-line change.
2. **The PDF's "Goes to: Result or Saved Games"** becomes "Done goes back to Result", since there are no saved games.

## Screens

| Screen (PDF) | Change |
|---|---|
| 11 Review | New (replaces the "Coming soon" page) |
| 14 How to Play | Piece selector, animated demo board, special rules |

The last "Coming soon" placeholder page is gone, and its widget was deleted.

## Dependencies added

None.

## Files

- **Created:**
  - `lib/features/review/game_review.dart` (positions, move numbers, labels)
  - `lib/features/review/screens/review_screen.dart`
  - `lib/features/how_to_play/piece_demos.dart` (the six demo scripts and a move helper)
  - `lib/features/how_to_play/widgets/piece_demo_board.dart`
  - Tests: `test/unit/review_and_demos_test.dart`, `test/widget/review_and_learning_test.dart`, `test/helpers/game_helpers.dart` (move helpers shared between widget tests)
- **Modified:**
  - `lib/features/how_to_play/screens/how_to_play_screen.dart`
  - `lib/shared/widgets/board/chess_board.dart` (adjustable slide speed, used by the slower demos)
  - `lib/core/navigation/app_router.dart` (Review route)
  - Tests: `test/widget/gameplay_test.dart` (now uses the shared helpers), `test/widget/navigation_flow_test.dart`
- **Deleted:** `lib/shared/widgets/placeholder_screen.dart`

## Testing performed

- `flutter analyze`: no issues.
- `flutter test`: **237 tests pass** (214 before, 23 new).
- Android `flutter build apk --debug` succeeds.

| Suite | New tests | What it covers |
|---|---|---|
| Review model | 6 | **Every position of a game with castling, en passant, a capture-promotion and checks matches a fresh replay** (the plan's exit criterion), and each move's slide data turns one position exactly into the next. Move numbering for White and Black, games starting with Black, check highlight, a game with no moves |
| Demos | 3 | Movement of every piece on an empty board, blocking and captures, and **every scripted demo move is legal for that piece**, with one capture per demo |
| Review screen | 7 | Opens on the final position with the mate in red; << < > >> and greyed-out ends; move list jumps; flip; Done and Back return to Result; fits on small phone, phone and tablet |
| How to Play | 7 | Pawn demo with dots; choosing a piece changes rule and demo; demo plays and loops (captured piece returns); reduced motion waits for taps; fits on all three sizes |

## Issues found → resolved

- **Two of my test games contained illegal moves.** The tests rejected them at once, and I corrected the test scripts. The app code was not affected.

## Known limitations

- As in Phase 4, I didn't check the new screens in Chrome, because the permission settings blocked starting a web server. Please look at them on your phone.

## Next phase

**Phase 6 – Polish:** capture and check animations, sounds, layout sweep on all screens and sizes, performance, error handling.

## How to test (on your phone)

1. Finish any game (e.g. Two Players: f3, e5, g4, Qh4#) → **Review Game**.
2. You see the mate position, "Move 2  … Qh4#", and the white king in red. **>** and **>>** are grey.
3. Tap **<**: the queen slides back to d8. Tap **<<**: the start position, and **<** and **<<** are grey.
4. Tap **>** a few times: each move slides in. Tap a move in the list (e.g. "e5"): the board jumps there.
5. Tap the ⇅ button: the board flips. **Done** returns to the Result screen.
6. **Home → How to Play:** the pawn demo runs by itself. Tap the knight, then the queen: rule text and demo change. Tap the board to skip ahead.
7. Optional: turn on *Settings → Accessibility → Remove animations* on the phone. The demo then waits for your taps.
