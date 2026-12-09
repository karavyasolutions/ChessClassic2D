import 'package:flutter/widgets.dart';

import 'app_colors.dart';

/// Visual configuration for the chessboard.
///
/// New board themes are added to [BoardTheme.all]; the selected theme id is
/// stored in settings, so adding one requires no other code change.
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

  /// Kept for older code paths: the frame colour (or none).
  Color get border => frame ?? const Color(0x00000000);

  Color labelOn(bool lightSquare) => lightSquare ? darkSquare : this.lightSquare;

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

  static const all = <BoardTheme>[neon, ocean, mint, classic];

  static const defaultTheme = neon;

  static BoardTheme byId(String? id) =>
      all.firstWhere((t) => t.id == id, orElse: () => defaultTheme);
}
