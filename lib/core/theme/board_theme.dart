import 'package:flutter/widgets.dart';

import 'app_colors.dart';

/// Visual configuration for the chessboard.
///
/// New board themes are added to [BoardTheme.all]; the selected theme id is
/// stored in settings, so adding one requires no other code change.
///
/// A theme is either flat colours ([lightSquare], [darkSquare]) or a
/// [texture]: a square image of the whole board (a1 dark) drawn under the
/// highlights. Textured themes keep their square colours as the average tone,
/// used for previews while the image loads.
@immutable
class BoardTheme {
  const BoardTheme({
    required this.id,
    required this.name,
    required this.lightSquare,
    required this.darkSquare,
    required this.pieceSet,
    this.selected = const Color(0xA6B5F23D),
    this.lastMove = const Color(0x7AFFCF4D),
    this.check = const Color(0xFFFF4D6D),
    this.legalMove = const Color(0x5214102B),
    this.hint = const Color(0x99FF4FA3),
    this.frame,
    this.glow = const Color(0x668B5CF6),
    this.radius = 14,
    this.dragTarget = const Color(0xE6FFFFFF),
    this.texture,
    this.frameTexture,
    this.frameWidth = 0,
    this.coordinateColor,
  });

  final String id;
  final String name;
  final Color lightSquare;
  final Color darkSquare;

  /// Folder name under `assets/pieces/`.
  final String pieceSet;

  final Color selected;
  final Color lastMove;
  final Color check;

  /// Dots and capture rings of legal moves.
  final Color legalMove;
  final Color hint;

  /// Solid frame around the board, or `null` for a frameless board.
  final Color? frame;

  /// Soft shadow around the board.
  final Color glow;

  /// Corner rounding of the board.
  final double radius;

  /// Outline of the square under a dragged piece.
  final Color dragTarget;

  /// Board image (asset path) drawn instead of flat squares, or `null`.
  final String? texture;

  /// Image tiled over the frame (asset path), or `null` for a plain [frame].
  final String? frameTexture;

  /// Frame thickness as a fraction of the board's side. Zero gives the thin
  /// default frame; [hasWideFrame] themes print the coordinates on the frame.
  final double frameWidth;

  /// Coordinate colour, when the default (the other square's colour) would
  /// be hard to read.
  final Color? coordinateColor;

  /// Kept for older code paths: the frame colour (or none).
  Color get border => frame ?? const Color(0x00000000);

  /// A frame wide enough to carry the coordinates, like a wooden board.
  bool get hasWideFrame => frame != null && frameWidth >= 0.03;

  /// Every image the theme draws, for precaching.
  List<String> get images => [?texture, ?frameTexture];

  Color labelOn(bool lightSquare) => coordinateColor ?? (lightSquare ? darkSquare : this.lightSquare);

  /// Default: lavender and electric violet.
  static const neon = BoardTheme(
    id: 'neon',
    name: 'Neon',
    lightSquare: Color(0xFFEEE8FF),
    darkSquare: Color(0xFF8C6CF0),
    pieceSet: 'classic',
  );

  static const ocean = BoardTheme(
    id: 'ocean',
    name: 'Ocean',
    lightSquare: Color(0xFFE5F3FF),
    darkSquare: Color(0xFF4C8EDB),
    pieceSet: 'classic',
    glow: Color(0x660EA5E9),
  );

  static const mint = BoardTheme(
    id: 'mint',
    name: 'Mint',
    lightSquare: Color(0xFFE9FBF2),
    darkSquare: Color(0xFF3DB58A),
    pieceSet: 'classic',
    glow: Color(0x552EE59D),
    selected: Color(0xA6FFCF4D),
    lastMove: Color(0x6622D3EE),
  );

  /// Dark frosted glass with a cyan edge light; fits the Neon Pop look.
  static const midnightGlass = BoardTheme(
    id: 'midnight_glass',
    name: 'Midnight',
    lightSquare: Color(0xFF3B3577),
    darkSquare: Color(0xFF1A1739),
    pieceSet: 'classic',
    texture: 'assets/boards/midnight_glass.jpg',
    glow: Color(0x8022D3EE),
    selected: Color(0x8CB5F23D),
    lastMove: Color(0x66FF4FA3),
    legalMove: Color(0x9922D3EE),
    hint: Color(0x99FFCF4D),
    coordinateColor: Color(0xB3B4AED6),
  );

  /// Maple and walnut squares in a thick walnut frame.
  static const walnut = BoardTheme(
    id: 'walnut',
    name: 'Walnut',
    lightSquare: Color(0xFFE6C792),
    darkSquare: Color(0xFF6B4429),
    pieceSet: 'staunton',
    texture: 'assets/boards/walnut.jpg',
    frame: Color(0xFF3A2314),
    frameTexture: 'assets/boards/walnut_frame.jpg',
    frameWidth: 0.045,
    radius: 8,
    glow: Color(0x4DFF9F43),
    selected: Color(0x99B5F23D),
    lastMove: Color(0x73FFD54A),
    legalMove: Color(0x661E1108),
    hint: Color(0x8C3FB8FF),
    coordinateColor: Color(0xFFEBD3A8),
  );

  /// White and green marble tiles in a polished green marble frame.
  static const marble = BoardTheme(
    id: 'marble',
    name: 'Marble',
    lightSquare: Color(0xFFEEEBE5),
    darkSquare: Color(0xFF24493F),
    pieceSet: 'staunton',
    texture: 'assets/boards/marble.jpg',
    frame: Color(0xFF18332C),
    frameTexture: 'assets/boards/marble_frame.jpg',
    frameWidth: 0.04,
    radius: 8,
    glow: Color(0x4D2EE59D),
    selected: Color(0x99B5F23D),
    lastMove: Color(0x73FFD54A),
    legalMove: Color(0x66081A15),
    hint: Color(0x8CFF4FA3),
    coordinateColor: Color(0xFFDDEBE3),
  );

  /// Green and buff vinyl, like a club tournament board.
  static const tournament = BoardTheme(
    id: 'tournament',
    name: 'Tournament',
    lightSquare: Color(0xFFEFEAD0),
    darkSquare: Color(0xFF6B9658),
    pieceSet: 'staunton',
    texture: 'assets/boards/tournament.jpg',
    radius: 10,
    glow: Color(0x402EE59D),
    selected: Color(0x99FFE14A),
    lastMove: Color(0x80F5E663),
    legalMove: Color(0x5C10240A),
    hint: Color(0x8C4F7CFF),
  );

  /// The original cream and purple board from the first mockups.
  static const classic = BoardTheme(
    id: 'classic',
    name: 'Classic',
    lightSquare: AppColors.cream,
    darkSquare: AppColors.purple,
    pieceSet: 'classic',
    selected: Color(0xCCFFD34E),
    lastMove: Color(0x80FFD34E),
    legalMove: Color(0xFF27BB79),
    hint: Color(0xAA2695F0),
    frame: Color(0xFFB9B3DE),
    glow: Color(0x00000000),
    radius: 2,
  );

  static const all = <BoardTheme>[neon, ocean, mint, midnightGlass, walnut, marble, tournament, classic];

  static const defaultTheme = neon;

  static BoardTheme byId(String? id) => all.firstWhere((t) => t.id == id, orElse: () => defaultTheme);
}
