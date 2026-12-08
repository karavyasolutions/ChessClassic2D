# Chess App – Technical Proposal & Implementation Plan

Status: **Approved 2026-12-07** (decisions in §0) · Phase 1 complete — see `docs/reports/PHASE_1_REPORT.md`
Sources: `chess.md` (requirements), `../Chess_Game_Plan.pdf` (product/design spec, 11 pages, 15 screen mockups)

---

## 0. Approved decisions (2026-12-07)

| Topic | Decision |
|---|---|
| Licence | **Option B**: closed source. `bishop` (MIT) for rules + own Dart engine, each behind its own interface |
| App identity | Application ID `com.ajay.chess`, display name `Chess` (personal project) |
| Two Players | Opens New Game with difficulty (and colour) hidden; offers "rotate board after each move" |
| Undo | Beginner and Easy only (Two Players: allowed) |
| Hints | Unlimited Beginner/Easy, 3 per game Medium, none Hard |
| Privacy policy | In-app placeholder now; hosted URL needed before Play release (**reminder at Phase 8**) |
| Git | Local repo, commit per phase, **no push without permission** |
| Testing | Android is the target; Chrome (Flutter web) used for development UI checks |

---

## 1. Current state of the repository

| Item | Finding |
|---|---|
| Project | Fresh `flutter create` scaffold, package `chess_game`, no app code yet (`lib/main.dart` is the counter demo) |
| Toolchain | Flutter **3.50.2** stable, Dart **3.14.2**, Android SDK + NDK 30.0 installed, Java 17 |
| Material | Uses `material_ui: ^1.1.0` (Material is a separate package in this Flutter line). Latest is 1.12.0 → bump |
| Android | `applicationId = com.example.chess_game`, debug signing for release, Kotlin DSL Gradle |
| Platforms | android / ios / web folders present. Only Android is targeted; others left untouched |
| Git | **Not a git repository** → recommend `git init` before Phase 1 so each phase is a reviewable commit |

Nothing exists that needs preserving, so Phase 1 restructures `lib/` freely.

---

## 2. What the PDF adds beyond chess.md

- **Visual direction**: dark navy background with small gold "star" dots, cyan `CHESS` wordmark on splash, gold screen titles, rounded pill buttons in green / blue / red / purple, cream + purple board, flat white/navy pieces with a bold outline.
- **Screen flow**: Splash → Home → {New Game → Gameplay → Result → (Rematch → Gameplay)}, Home → How to Play / Puzzles / Settings / Saved Games. Selecting, Check, Promotion are **states of the game screen**, not separate routes.
- **Animations**: smooth slide, small capture effect, **king shake on check**.
- **How to Play**: links to Puzzles; "GOT IT" button.
- **Engine fallback**: PDF explicitly allows "a simple minimax search with alpha-beta pruning for lower levels".
- **Later (not V1)**: opening explorer, online play, move analysis/coaching. Architecture leaves room, no work now.

**Spec conflicts to resolve (my proposed resolution):**
1. PDF: "Two Players … open directly from Home"; chess.md: "Hide difficulty for Two Players" on New Game. → Two Players opens the New Game screen in two-player mode (clock + board-flip option only).
2. Undo on Medium/Hard is not specified. PDF says "undo and hints on lower levels". → Undo enabled Beginner/Easy only; Medium/Hard: no undo. Two Players: undo allowed (both players), no hints.
3. "Limit hints" on Medium → 3 hints per game (configurable constant).

---

## 3. ⚠️ Key decision: licensing (blocks Phase 2)

Every **maintained** Dart chess package is **GPL-3.0**:

| Package | Purpose | Version / updated | License |
|---|---|---|---|
| `dartchess` (Lichess) | rules, FEN/PGN/SAN | 0.15.0 · Nov 2026 | **GPL-3.0** |
| `chessground` (Lichess) | board widget | 11.1.0 · Nov 2026 | **GPL-3.0** |
| `multistockfish` | Stockfish 19 native | 0.7.1 · Nov 2026 | **GPL-3.0** |
| `stockfish` | Stockfish native | 1.8.1 · Feb 2026, Dart `<3.0` constraint | GPL-3.0, **incompatible** |
| `chess` (chess.js port) | rules | 0.8.1 · 2023, Dart `<3.0` | BSD, **incompatible / abandoned** |
| `bishop` | rules, FEN/PGN/SAN, variants | 2.0.1 · Dec 2026 | **MIT** |

Linking any GPL package into the app makes the whole app GPL: you must publish the complete source code of every released version under GPL-3.0 (Play Store distribution is allowed; Lichess does exactly this).

### Option A – Open-source app (GPL-3.0)
- Rules: `dartchess` (battle-tested by millions of Lichess mobile users).
- Engine: `multistockfish` (Stockfish 19) for Medium/Hard, using `Skill Level` / `UCI_LimitStrength`; own simple search for Beginner/Easy.
- ✅ Lowest correctness risk, strongest engine.
- ❌ Source code must be public. Native library adds ~size, needs 16 KB page-size compliance check for Play.

### Option B – Closed-source app (permissive stack) — **recommended unless the company is happy to publish source**
- Rules: `bishop` (MIT), wrapped behind our own `ChessRules` interface and **validated with perft tests** (known node counts for standard test positions) plus targeted rule tests before we rely on it. If it fails validation, fallback is our own bitboard-free 0x88 rules module (well-understood, perft-verifiable, ~1.5k LOC).
- Engine: own Dart engine in a background isolate: alpha-beta + iterative deepening + quiescence search + transposition table + piece-square tables. Realistic strength ≈ club level (1600–1900), plenty for "Hard" in a casual app.
- ✅ No source-disclosure obligation; no native code; small APK.
- ❌ More work on the engine (Phase 3 grows), weaker top level than Stockfish.

**Either way** the architecture puts rules and engine behind interfaces (`ChessRules`, `ChessEngine`), so switching later is a contained change.

✅ **Decided: Option B.**

---

## 4. Recommended stack

| Concern | Choice | Why |
|---|---|---|
| State management | `flutter_riverpod` 3.x | Compile-safe DI, easy to test game controller without widgets, fine-grained rebuilds. (Bloc is fine too; Riverpod is less boilerplate for this size.) |
| Navigation | `go_router` 18.x | Declarative routes, typed params, Android back handling via `PopScope` |
| Rules | `dartchess` (A) / `bishop` (B) | see §3 |
| Board widget | **Custom** (`CustomPaint` + piece widgets) | PDF design is specific; we need control over highlights, drag, animation, flip. `chessground` is GPL and Lichess-styled |
| Engine | `multistockfish` + own search (A) / own search (B) in a long-lived `Isolate` | Off main thread, cancellable |
| Database | `drift` 2.x (SQLite, MIT) | Typed queries, migrations, sorting/filtering saved games, unique constraints to avoid duplicates. Hive is weaker for relational listing & migrations |
| Settings | `shared_preferences` | Simple key-value, instant writes |
| Audio | `flutter_soloud` | Low-latency, built for game SFX, preloads sounds. Fallback: `audioplayers` |
| Vibration | Flutter `HapticFeedback` (no package) | No dependency, no permission needed |
| Piece/logo graphics | `flutter_svg` | Vector pieces scale crisply on any board size |
| Launcher icon / native splash | `flutter_launcher_icons`, `flutter_native_splash` (dev deps) | Regenerate from one source image when your logo arrives |
| Tests | `flutter_test`, `integration_test`, `mocktail` | Unit + widget + on-device |

No network packages at all. `INTERNET` permission is removed from the release manifest.

---

## 5. Architecture

Feature-based, layered. Domain code (rules, clock, engine, game controller) is pure Dart with no Flutter imports, so it is unit-testable.

```
lib/
  main.dart                     # bootstrap: ProviderScope, load settings, run app
  app.dart                      # MaterialApp.router, theme
  core/
    theme/        app_colors.dart, app_theme.dart, app_text_styles.dart, board_theme.dart
    navigation/   app_router.dart, routes.dart
    database/     app_database.dart (drift), tables/, daos/
    services/     sound_service.dart, haptics_service.dart, settings_repository.dart
    constants/    time_controls.dart, difficulty.dart, assets.dart (all asset paths in one place)
    utils/
  chess/                        # domain core, shared by game/review/puzzles
    rules/        chess_rules.dart (interface), <lib>_rules.dart (adapter), models (Square, Move, Piece, Position)
    engine/       chess_engine.dart (interface), engine_isolate.dart, search/ (eval, alpha-beta, TT),
                  difficulty_profile.dart
    clock/        chess_clock.dart (timestamp-based)
    notation/     pgn_codec.dart
  features/
    splash/  home/  new_game/
    game/         controller/ game_controller.dart (Riverpod Notifier), game_state.dart
                  screens/ game_screen.dart
                  widgets/ player_bar, clock_view, captured_pieces, promotion_picker,
                           game_menu_sheet, game_controls, check_banner
    result/  review/  puzzles/  saved_games/  how_to_play/  settings/
  shared/
    widgets/      board/ (chess_board.dart, board_painter, piece_widget, drag layer, mini_board)
                  pill_button (primary/secondary/destructive), app_card, app_dialog,
                  app_bottom_sheet, starry_background, empty_state, loading_indicator,
                  screen_scaffold
assets/
  logos/ (placeholder_logo.svg)   pieces/default/ (wK.svg … bP.svg)
  sounds/ (move, capture, check, win)   puzzles/ (puzzles.json)   images/   icons/
test/   unit, widget, golden
integration_test/
```

**Data flow (game):** UI → `GameController` (Riverpod) → `ChessRules` validates → new immutable `GameState` (position FEN, move list in SAN/UCI, captured pieces, clock snapshot, status) → UI rebuilds only listening widgets. Computer turn → `ChessEngine.bestMove(fen, profile)` in isolate → result **re-validated** by `ChessRules` → applied. Every state change → autosave (debounced) to drift.

**Replaceable branding:** logo, launcher icon, and piece set are referenced only through `core/constants/assets.dart`; swapping files requires no code change. Board colours live in `BoardTheme` (list of themes, one now) for future themes.

---

## 6. Design details for the hard parts

### Chessboard widget
- `LayoutBuilder` → `side = min(maxWidth, maxHeight)` → `SizedBox.square`; square size = side/8 (exact, no rounding drift).
- Layers: squares (`CustomPaint`, repaint only on theme change) → highlights (last move, selected, check red, hint) → legal-move dots/rings → pieces (positioned, `AnimatedPositioned`/explicit tween for slide) → drag overlay.
- One coordinate mapper `squareAt(Offset, flipped)` used by tap and drag, unit-tested for both orientations.
- File/rank labels painted inside the edge squares (optional via setting).
- `MiniBoard` (static, no interaction) for Saved Games, Result, Splash.

### Engine & difficulty
- One long-lived isolate; requests carry an id; cancel = send new id / `stop`, stale results ignored. Engine move always re-validated against legal moves; on invalid/timeout → fall back to a random legal move and log.

| Level | Behaviour (Option B own engine) | Option A | Hints | Undo | Legal dots |
|---|---|---|---|---|---|
| Beginner | depth 1–2, ~35% chance pick from weaker moves | own engine | unlimited | yes | forced on |
| Easy | depth 2, small eval noise | own engine | unlimited | yes | setting |
| Medium | depth 4 + quiescence | Stockfish skill ~8 | 3 / game | no | setting |
| Hard | iterative deepening, ~2 s budget, TT, QS | Stockfish skill 20, time-limited | none | no | setting |

Minimum "thinking" delay (~400 ms) so instant replies don't feel jarring.

### Chess clock
- Stores `remainingMs` per side + `runningSince` (monotonic `Stopwatch` while app alive, wall-clock timestamp for persistence). Displayed time = remaining − (now − runningSince); a `Ticker` only repaints, never decrements.
- Move → stop side A (commit elapsed, add increment), start side B.
- Pause on menu, promotion dialog? (no — promotion is part of the player's move, clock keeps running), app backgrounded (`AppLifecycleListener`) → clock paused and game autosaved. Resume restarts from saved remaining time.
- Time controls: No clock, 3+2, 5+0, 10+0 (default, matches PDF), 15+10, 30+0.
- Timeout: if flagged side's opponent has insufficient mating material → draw (FIDE rule), else loss.

### Persistence (drift schema)
- `games`: id (uuid), mode, difficulty, player_color, start_fen, current_fen, moves_uci (text), pgn, clock_json, time_control, status (active/finished), result, termination_reason, hints_used, created_at, updated_at.
  One row per game; autosave updates in place (no duplicates). "Continue" on Home = most recent `active` row.
- `puzzle_progress`: puzzle_id (PK), solved, attempts, hints_used, completed_at.
- Settings in `shared_preferences`: sound, vibration, show_legal_moves, confirm_resign, show_coordinates, board_theme, last_color, last_difficulty, last_time_control, has_seen_tutorial.
- Restore = replay `moves_uci` from `start_fen` (guarantees history and position agree; `current_fen` is a cross-check). All DB calls wrapped; failures show a non-blocking error and never crash a game.

### Puzzles
- Source: **Lichess puzzle database — CC0 (public domain)**. Script curates ~300 puzzles (mate-in-1, mate-in-2, fork, pin, skewer, hanging piece…) into `assets/puzzles/puzzles.json`:
  `{ "id", "fen", "moves": ["e2e4", ...], "themes": [...], "rating" }`.
- Opponent's replies auto-played; for mate puzzles **any** mating move on the last step is accepted. Hint = highlight the piece to move, second hint = show the move. Adding puzzles = editing JSON only.

### Visual assets (my responsibility)
- **Pieces**: original SVG set drawn to match the PDF (flat, bold outline, white with navy outline / navy with white outline, consistent bounding box). 12 files.
- **Logo/icon placeholders**: simple wordmark + king glyph SVG; generated PNGs for launcher/adaptive icon.
- **Sounds**: CC0 sources (e.g. Kenney.nl) or synthesized originals; licences recorded in `ASSETS_LICENSES.md`.
- **Background**: `StarryBackground` widget painting the gold dots seen in every mockup.

---

## 7. Phased roadmap

Each phase ends with: tests run, `flutter analyze` clean, run on emulator (phone + tablet AVD), development report (format from chess.md §15), and a pause for your review.

| Phase | Scope | Exit criteria |
|---|---|---|
| **0 – Decisions & setup** | Licence option A/B; `git init`; confirm package id (e.g. `com.<company>.chess`) | Decisions recorded |
| **1 – Foundation** | Folder structure, deps, Riverpod, GoRouter with all 15 routes/states stubbed, theme (palette, typography), reusable widgets, starry background, placeholder logo + launcher icon, piece SVG set, static board, Splash, Home (Continue, exit confirm), New Game (remembered choices, mode-aware) | App navigates end-to-end; widget tests for Home/New Game; screenshots vs PDF |
| **2 – Board & rules** | Rules adapter + **perft & rule test suite** (castling, EP, promotion, pins, discovered check, mate, stalemate, 3-fold, 50-move, insufficient material); interactive board (tap, drag, legal dots, last move, check), promotion picker, flip, captured pieces, two-player game playable | All rule tests green; full game playable on device |
| **3 – Computer & clock** | Engine isolate, 4 difficulty profiles, colour/random, cancellation, move validation, chess clock with lifecycle handling | Engine never blocks UI (frame timing check); clock tests with fake time; 50 engine-vs-engine games with zero illegal moves |
| **4 – Gameplay features** | Undo, hints (limits), resign (confirm), draw offer/accept, game menu (pause), result screen (reason, moves, duration), rematch | Every game-ending path reachable & tested |
| **5 – Persistence & review** | drift DB, autosave, Continue, Saved Games list (mini boards, delete confirm), restore exact state, Review screen (<< < > >>, move no. + SAN), settings persistence | Kill-app/restart tests restore identical position, history, clocks |
| **6 – Puzzles & learning** | Puzzle dataset + curation script, puzzle screen (validate, hint, skip, progress), How to Play with animated mini-board demos, first-launch tutorial | Every bundled puzzle auto-verified by a test (solution legal, mate puzzles end in mate) |
| **7 – Polish** | Slide/capture animations, king shake, check banner, sounds, haptics, small-phone & tablet layouts, overflow sweep, rebuild/perf profiling, error/empty states | Tested on small (360×640), standard, and 10" tablet AVDs; no overflow; 60 fps on board |
| **8 – Release prep** | Final logo & icon (when provided), adaptive icon, native splash, app id, permissions review (no INTERNET), release signing, AAB build, licences screen, privacy policy page + hosted URL, Play listing text & screenshots, current target-SDK / Play policy check | Signed AAB installs and runs offline; checklist in chess.md §14 fully ticked |

---

## 8. Risks

| Risk | Impact | Mitigation |
|---|---|---|
| GPL obligations (Option A) | Must publish source | Decide upfront (§3) |
| `bishop` rule bugs (Option B) | Illegal/missed moves | Perft + rule tests in Phase 2 before UI depends on it; own-rules fallback |
| Own engine too weak/slow (B) | "Hard" not challenging | Time-budgeted iterative deepening; tune in Phase 3; measure vs. known test suites |
| Stockfish native lib (A) | APK size, 16 KB page-size Play requirement, ABI coverage | Verify `multistockfish` builds with 16 KB alignment; test on arm64 + x86_64 emulator |
| Clock drift / backgrounding | Wrong times, unfair timeouts | Timestamp-based clock, lifecycle pause, unit tests with fake clock |
| Saved state desync | Corrupted saves | Restore by replaying moves; FEN cross-check; schema migrations via drift |
| Small screens | Overflow with board + bars + controls | Board sized from remaining space after fixed bars; tested on 360×640 |
| Final branding late | Release blocked | All branding via one asset map + regenerate icons with one command |
| Play policy changes | Rejection | Re-check target SDK, Data Safety form, privacy URL at Phase 8 |

---

## 9. Open questions for review

1. **Licence: Option A (open-source, Stockfish) or Option B (closed-source, own engine)?**
2. Android application ID and app display name?
3. OK with the spec-conflict resolutions in §2 (Two Players → New Game screen; undo only Beginner/Easy; 3 hints on Medium)?
4. Where will the privacy policy be hosted (needs a public URL for Play Console)?
5. May I run `git init` and commit at the end of each phase?
