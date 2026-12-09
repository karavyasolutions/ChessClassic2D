# Asset licences

Every visual and sound asset in this app is original work created for it,
except the Poppins font (below). No third-party images or recordings are bundled.

| Asset | Location | Source | Licence |
|---|---|---|---|
| Chess pieces, Classic set (12 SVGs) | `assets/pieces/classic/` | Drawn for this app; regenerate with `python3 tool/generate_pieces.py classic` | Owned by the app owner |
| Chess pieces, Staunton set (12 SVGs) | `assets/pieces/staunton/` | Drawn for this app (shaded turned-wood style); regenerate with `python3 tool/generate_pieces.py staunton` | Owned by the app owner |
| Board textures: Walnut, Marble, Tournament, Midnight Glass, and the walnut and marble frames | `assets/boards/` | Synthesised from seeded noise; regenerate with `python3 tool/generate_board_textures.py` (Pillow) | Owned by the app owner |
| Sound effects (move, capture, check, win, lose, draw) | `assets/sounds/` | Synthesised from sine tones and noise; regenerate with `python3 tool/generate_sounds.py` | Owned by the app owner |
| Placeholder launcher icon | `assets/icons/` | Generated with `python3 tool/generate_launcher_icons.py`; **to be replaced by the owner's final icon** | Owned by the app owner |
| Board, background, buttons | Drawn in code | Flutter widgets and painters | Owned by the app owner |
| Poppins font (Regular, Medium, SemiBold, Bold, ExtraBold) | `assets/fonts/` | Indian Type Foundry, via Google Fonts | SIL Open Font License 1.1 (`assets/fonts/OFL.txt`): free to bundle in commercial apps |

Third-party code (packages) is listed in-app by Flutter's licence page
(added in the release phase) and in `pubspec.lock`.
