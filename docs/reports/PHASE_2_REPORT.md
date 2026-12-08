# Phase 2 Report – Chessboard and Rules

Date: 2026-12-08 · Status: **Complete** (on-device check by you pending, see "How to test")

Goal (chess.md §13): a fully playable two-player chessboard with correct chess rules.

## Features completed

| # | chess.md task | Result |
|---|---|---|
| 1 | Integrate chess rules library | `bishop` 2.0.1 (MIT) behind the app's own `ChessRules` interface |
| 2–4 | Board, pieces, initial position | The real position from the rules engine is shown; no hard-coded moves |
| 5–6 | Tap-to-select, tap-to-move | Tap a piece, then a highlighted square. Tap again to deselect, or tap another of your pieces to switch |
| 7 | Drag-and-drop | The piece lifts (larger, above the finger) and the square under it is outlined. An illegal drop puts it back and keeps it selected |
| 8–9 | Legal moves, selected piece | Green dots on empty squares, rings on captures; gold selected square. Follows the "Show legal moves" setting (always on in Beginner) |
| 10 | Last move | Both squares highlighted |
| 11 | Captures | Captured pieces shown in each player bar, plus the material lead ("+3") |
| 12–14 | Castling, en passant, promotion | All enforced by the rules engine. Promotion shows the "Choose a piece" panel from the PDF (Queen outlined as default). The board changes only after the choice; Back or ✕ cancels |
| 15 | Check | Red king square, "CHECK!" at the top, "White/Black king is in check" under the board (as in the Check mockup); only moves that escape check are allowed |
| 16 | Checkmate | "CHECKMATE!" plus a result sheet: Play again / Home / View board |
| 17 | Draws | Stalemate, threefold repetition, fifty-move rule and insufficient material end the game automatically |
| – | Two Players: "Rotate board after each move" | The board turns to the side to move 0.45 s after each move |
| – | Move animation | Pieces slide (200 ms); when castling the rook slides too. A piece you dragged doesn't slide again |
| – | Leaving a game | Back during a game asks "Leave game?" (saving games arrives in Phase 5) |
| – | Haptics | Light buzz for a move, medium for a capture, strong for check or game end (follows the Vibration setting) |

## Decisions made in this phase (please confirm)

1. **Draws by threefold repetition and the fifty-move rule end the game automatically.** In over-the-board chess a player must *claim* these draws. Automatic draws are simpler and common in mobile apps. If you prefer a "Claim draw" button instead, it fits naturally into Phase 4 (draw offers).
2. **Draw rules follow FIDE exactly, implemented in our own code.** Bishop's versions were too loose. It missed king and bishop against king and bishop with both bishops on the same square colour. It also treated positions as different when only an impossible en-passant capture differed, so some repetitions went uncounted. Bishop still handles all move legality; tests cover both rules.
3. **Against the Computer, you move both sides for now.** The engine arrives in Phase 3; a note under the board says so.
4. **Clocks show the starting time but don't run yet.** Running clocks, timeouts and pausing are Phase 3, as planned.

## Screens

| Screen (PDF) | State |
|---|---|
| 4 Game Board | Playable |
| 5 Select Piece | Done (selected square, legal dots, tap or drag) |
| 6 Middle Game | Done (last move, captured pieces). Undo is Phase 4 |
| 7 Check | Done (red king square, CHECK!, warning line) |
| 8 Promotion | Done (four piece buttons, Queen default) |
| 10 Result | Temporary result sheet; the full Result screen is Phase 4 |

## Dependencies added

| Package | Version | Licence | Why |
|---|---|---|---|
| `bishop` | ^2.0.1 | MIT | Legal moves, SAN, FEN (decision 1, Option B) |

## Files

- **Created:**
  - `lib/chess/models/chess_move.dart` (move, move record, piece movement)
  - `lib/chess/models/game_outcome.dart`
  - `lib/chess/rules/chess_rules.dart` (interface)
  - `lib/chess/rules/bishop_rules.dart` (adapter)
  - `lib/chess/rules/draw_rules.dart` (FIDE draw rules)
  - `lib/features/game/controller/game_state.dart`
  - `lib/features/game/controller/game_controller.dart`
  - `lib/shared/widgets/game/promotion_picker.dart`
  - Tests: `test/unit/rules/{perft,rules,draw_rules}_test.dart`, `test/unit/game_controller_test.dart`, `test/widget/gameplay_test.dart`
- **Modified:**
  - `lib/shared/widgets/board/chess_board.dart` (now interactive: tap, drag, slide animation)
  - `lib/features/game/screens/game_screen.dart` (driven by the controller)
  - `lib/shared/widgets/game/player_bar.dart` (material lead)
  - `lib/core/theme/board_theme.dart` (drag-target colour)
  - `lib/core/constants/game_options.dart` (optional start position, for tests now and saved games later)
  - `pubspec.yaml`

## Architecture notes

- **UI → `GameController` (Riverpod) → `RulesGame` → new immutable `GameState`.** The board widget knows nothing about chess rules: it draws a position and reports taps and drags.
- **Replaceable rules library:** only `bishop_rules.dart` imports `bishop`. Swapping libraries means writing one new class and changing one provider (`chessRulesProvider`).
- **Game endings** (checkmate, stalemate and the draws) are decided in our adapter from facts bishop provides. Resignation, agreement and timeout will come from the controller in Phases 3–4.
- **Ready for later phases:**
  - Each move is stored with its SAN, FEN, captured piece, and flags for check, mate, castling and en passant, ready for move lists, saved games and review.
  - Undo is already supported by the rules layer.

## Testing performed

`flutter analyze`: no issues. `flutter test`: **121 tests pass** (44 from Phase 1 + 77 new).

| Suite | Tests | What it covers |
|---|---|---|
| Perft (`perft_test.dart`) | 6 | Counts every legal move sequence from 6 standard test positions and compares with the published counts (chessprogramming.org). Covers castling, en passant, promotion, pins and checks. Runs through our adapter, and checks that undo restores the exact position |
| Rules (`rules_test.dart`) | 43 | Every item in the chess.md §14 "Chess Rules" checklist: initial board, all six pieces, captures, illegal moves, king safety, castling (each restriction), en passant (including the pinned case), promotion (all 4 pieces, both colours, with capture), pins, discovered check, check, checkmate, stalemate, threefold repetition (including en-passant and castling-rights cases), fifty-move rule (including mate on the 100th half-move winning), insufficient material, undo, SAN, invalid-FEN rejection |
| Draw rules (`draw_rules_test.dart`) | 5 | Dead-position cases (e.g. same- vs opposite-coloured bishops, K+N vs K+N stays playable), repetition key, half-move clock |
| Controller (`game_controller_test.dart`) | 11 | Selecting and moving, drag and drop, promotion choose and cancel, captured pieces, check, checkmate stopping input, restart |
| Game screen (`gameplay_test.dart`) | 12 | Real taps and drags on the screen: legal dots, illegal drop rejected, check display, checkmate result sheet and Play again, promotion picker, cancelling with Back, flipped board as Black, auto-rotate, leave-game confirmation, picker layout on small phone, phone and tablet |

**Android:** `flutter build apk --debug` succeeds.

**Not done in this phase:** the Chrome screenshot check. Starting a background web server and headless Chrome was blocked by this session's permission settings. Please check the visuals on your phone (steps below).

## Issues found → resolved

- **Back button during a first-move promotion** left the game instead of cancelling the promotion. Caught by a widget test and fixed.
- **Bishop's draw detection is looser than FIDE** (see decision 2). Replaced with our own rules.
- Several test positions were wrong (my errors, not the app's), and the suite caught them:
  - a mistyped FEN for perft position 6;
  - two squares whose colour I had mixed up;
  - piece-movement positions that were already draws by insufficient material.

## Remaining work

- Your check on a phone.
- Your answer on decision 1 (automatic draws vs claim button).

## Next phase

**Phase 3 – Computer opponent and clock:**
- Our own engine running in a background isolate, with the 4 difficulty levels.
- Moves are cancellable and re-validated before they're played.
- Running chess clocks with increment and timeout.
- Clocks pause when the app goes to the background.

One technical note for Phase 3: bishop's move generation is fairly slow (about 135k positions/s in tests). That is fine for Beginner to Medium. For a strong Hard level, the engine may need its own fast move generator, still checked against bishop. I'll report on this in Phase 3 before deciding.

## How to test (on your phone)

```bash
flutter run      # with the phone connected over Wi-Fi as before
```

1. **Two Players → Start.**
   - Tap a pawn: green dots appear. Tap a dot: the pawn slides there and the last move stays highlighted.
   - Drag a knight to a legal square, then try dropping a piece on an illegal square (it goes back).
2. **Castling:** play 1.e4 e5 2.Nf3 Nc6 3.Bc4 Bc5, then move the king two squares right. The rook slides too.
3. **Check:** play 1.e4 d6 2.Bb5+. You should see a red king square, "CHECK!" and "Black king is in check", and only blocking moves work.
4. **Checkmate:** play 1.f3 e5 2.g4 Qh4#. You should see "CHECKMATE!" and the result sheet; try **Play again**.
5. **Promotion:** push a pawn to the last rank. The "Choose a piece" panel appears; pick a Knight. Try ✕ or Back to cancel.
6. **Captures:** captured pieces and "+N" appear in the player bars.
7. **Rotate board:** New Game → Two Players → turn on "Rotate board after each move". The board turns after each move.
8. **Leave game:** after a move, press Back. You should see "Leave game?".
9. **Show legal moves off:** turn it off in Settings and check the dots are gone (Beginner difficulty still shows them).
