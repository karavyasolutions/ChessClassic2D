# Phase 3 Report – Computer Opponent and Clock

Date: 2026-12-09 · Status: **Complete** (on-device check by you pending, see "How to test")

Goal (chess.md §13): a working single-player chess game against the computer.

## Features completed

| # | chess.md task | Result |
|---|---|---|
| 1 | Integrate a chess engine | Our own engine (no Stockfish, so no GPL obligations; see "Engine and licensing") |
| 2–5 | Beginner, Easy, Medium, Hard | Four playing strengths, matching the PDF's descriptions (table below) |
| 6–7 | Player colour, random colour | Playing Black: the board is flipped and the computer opens. Random picks either side |
| 8 | Background processing | On Android every search runs in a background isolate; the board stays responsive |
| 9 | Cancellation | Restart, leaving the game, backgrounding or a timeout stop the search at once (the isolate is killed). A late reply can never be played |
| 10 | Validate engine responses | Every computer move is checked against the rules library before it is played. An invalid move or an engine error falls back to a random legal move, so the game never stalls |
| 11 | Chess clocks | Running clocks with increment, timeout, and pause/resume when the app goes to the background (details below) |
| 12 | Offline play | No network use anywhere |
| – | Status line | "Your move" or "Computer is thinking…" |

### Difficulty levels

| Level | PDF says | What the engine does |
|---|---|---|
| Beginner | "Often makes mistakes" | Looks 1 move ahead. About 1 move in 3 is a deliberately weaker choice, never more than ~3.5 pawns worse than the best; otherwise it varies among good moves |
| Easy | "Looks 1–2 moves ahead" | Looks 2 half-moves ahead plus captures. Mostly picks the best move, occasionally a slightly weaker one |
| Medium | "Looks about 3–4 moves ahead" | Looks 4 half-moves ahead plus captures; plays its best move |
| Hard | "Stronger search engine" | Searches as deep as about 2 s allows (depth 6–8 on this computer, likely 5–7 on a phone), with the full set of search techniques |

All levels need at least 0.4 s to reply, so instant answers don't feel abrupt. With a clock, the computer also limits its thinking to about 1/30 of its remaining time plus most of the increment.

### Clock

- Time is calculated from timestamps (time remaining minus time since that side's turn began), never by counting down a timer, as the spec requires. The screen timer only redraws.
- The clock of the side to move starts with the game. A move stops the mover's clock, adds the increment, and starts the opponent's.
- **Timeout:** the flag is detected precisely. A move made after the flag fell doesn't count. Running out of time loses, unless the opponent has no material that could ever checkmate; then it's a draw (FIDE rule 6.9).
- **App in the background:** both clocks and the computer pause, and resume when you return.
- **Saving and restoring:** the clock can produce an exact snapshot and be restored from it, ready for saved games in Phase 5.

## Engine and licensing

- **Decision (per Option B):** our own engine, MIT-compatible, no GPL code. Stockfish was evaluated in the Phase 0 proposal and rejected for the closed-source app.
- **A second, fast board for the engine.** Bishop computes about 135k positions per second, too slow for a strong Hard level. So the engine searches on its own compact board, which runs at about 1 million positions per second.
  - This is the one significant architecture addition this phase.
  - The engine's board doesn't decide what's legal in the game; bishop does. Every engine move is re-checked by bishop before it's played.
  - The engine's board is tested against the published perft counts and compared move-for-move with bishop over 200 random games (5,000+ positions).
- **Separate interfaces,** as you asked: `ChessRules` and `ChessEngine` are independent. Either could be replaced (for example by a licensed native engine) by changing one provider.
- **Evaluation:** piece-square tables written for this app.

## Decisions made in this phase (please confirm)

1. **The clock starts as soon as the game starts.** This is standard over-the-board practice. Some apps only start after the first move instead.
2. **Beginner's mistakes are capped at about 3.5 pawns.** It never throws away its queen or misses a completely free queen; it loses smaller material and plays imprecisely. Truly random blunders would feel artificial.
3. **Pausing:** in this phase, clocks pause only when the app goes to the background. The pause button and game menu are Phase 4.
4. **Two Players with a clock:** clocks run for both players in the same way.
5. **From Phase 2, still open:** draws by repetition and the fifty-move rule are automatic. Tell me if you want a "Claim draw" button in Phase 4.

## Screens

| Screen (PDF) | Change |
|---|---|
| 3 New Game | The colour, difficulty and clock choices now take effect |
| 4 Game Board | Plays against the computer, with running clocks and "Computer is thinking…" |

## Dependencies added

None. The engine and clock are pure Dart.

## Files

- **Created:**
  - `lib/chess/clock/chess_clock.dart`
  - `lib/chess/engine/chess_engine.dart` (interface, strengths, request and reply)
  - `lib/chess/engine/background_chess_engine.dart`
  - `lib/chess/engine/engine_search.dart`
  - `lib/chess/engine/core/{engine_board,evaluation,search}.dart`
  - `lib/chess/engine/runner/engine_runner_{io,web}.dart`
  - `lib/shared/widgets/game/live_clock.dart`
  - Tests: `test/unit/chess_clock_test.dart`, `test/unit/engine/{engine_board,engine}_test.dart`
- **Modified:**
  - `lib/features/game/controller/game_controller.dart` (computer turns, clocks, timeout, pause)
  - `lib/features/game/controller/game_state.dart` (thinking, paused)
  - `lib/features/game/screens/game_screen.dart` (live clocks, status, lifecycle)
  - `lib/shared/widgets/game/player_bar.dart` (live clock slot)
  - `lib/chess/rules/draw_rules.dart` (mating material for timeouts)
  - Tests: `test/helpers/pump_app.dart` (stand-in engine and fake clock for widget tests), `test/unit/game_controller_test.dart`, `test/unit/rules/draw_rules_test.dart`, `test/widget/{gameplay,navigation_flow}_test.dart`

## Testing performed

`flutter analyze`: no issues. `flutter test`: **174 tests pass** (121 before, 53 new). Android `flutter build apk --debug` and `flutter build web` both succeed.

| Suite | New tests | What it covers |
|---|---|---|
| Clock | 8 | Runs only for the side to move, increment, pause/resume (including 2 h in the background), flag at exactly zero, **no drift over 1,000 moves**, stop, snapshot/restore. All with fake time |
| Engine board | 9 | Perft on 7 reference positions (deeper than the bishop suite), **move-for-move match with bishop over 5,000+ positions**, hash consistency, UCI |
| Engine | 17 | Mate in 1 and 2, takes a hanging queen, saves an attacked queen, promotes, avoids repetition when winning, each level's behaviour, Hard's time budget, background isolate, **cancel within 2 s**, a new request replacing an old one, and **50 engine-vs-engine games with zero illegal moves** (all moves checked by bishop; exit criterion from the plan) |
| Controller | 11 | Engine asked after the human's move, reply validated and played, computer's pieces locked, stale reply after restart ignored, pause cancels and resume restarts, engine failure falls back to a legal move, clock-based time budget, clock switching, move after flag loses, timeout draw rule, clock stops at game end |
| Draw rules | 2 | Mating material for timeouts |
| Game screen | 6 | Computer opens as White, automatic reply, "Computer is thinking…", illegal engine move rejected, clocks and increment on screen, timeout result, background pause |

**Exit criterion "engine never blocks the UI":** covered by design, since all searching happens in a background isolate on Android, and by the isolate tests. A frame-timing measurement needs a real device. Please watch for stutter while the computer thinks on Hard (step 3 below).

## Issues found → resolved

- **The engine could keep postponing a promotion.** Its capture search counted quiet promotions, so "promote next move" looked as good as "promote now". Found by a test; fixed.
- **Riverpod error when a game closed.** It came from reading a provider inside its disposal callback, which Riverpod forbids. Found by tests; fixed.
- Some older tests assumed the computer didn't move and clocks didn't run; they were updated. I also replaced three weak tests of my own with meaningful ones.

## Known limitations

- **Chrome (development only):** browsers can't run the engine in the background. So in Chrome the screen pauses briefly while the computer thinks, up to about 2 s on Hard. This doesn't affect Android.
- **Hard on a phone** will search less deeply than on this computer, because phones are slower. Expect depth 5–7.

## Remaining work

- Your check on a phone (below).
- Your answers to the decisions above.

## Next phase

**Phase 4 – Gameplay features:**
- Undo (Beginner and Easy; Two Players to be confirmed).
- Hints: unlimited on Beginner and Easy, 3 on Medium.
- Resign with confirmation, and draw offers.
- The game menu (Resume / Save / Sound / Home) with clock pause.
- The full Result screen.
- Rematch.

## How to test (on your phone)

```bash
flutter run      # phone connected over Wi-Fi as before
```

1. **Play Computer → White → Beginner → No clock.** Make a move. You see "Computer is thinking…" and a reply within about a second. You can't touch Black's pieces. Play on: Beginner should make noticeable mistakes.
2. **Black → Easy.** The board is flipped and the computer opens as White.
3. **Hard.** The computer thinks about 2 s per move. While it thinks, scroll or tap around: the screen must stay smooth.
4. **Medium vs Easy:** Medium should feel clearly stronger (for example it takes pieces you leave hanging).
5. **Clock:** choose 3 | 2.
   - Your clock counts down only on your turn.
   - After your move, about 2 s is added.
   - The computer's clock runs while it thinks.
6. **Background:** with a clock running, press Home on your phone and wait 30 s, then come back. Neither clock moved.
7. **Timeout:** choose 3 | 2 and don't move. After 3 minutes you see "TIME OUT" and "Computer wins".
8. **Random colour:** start a few games with Random. You get White sometimes and Black sometimes.
9. **Two Players with a clock:** both clocks run alternately.
