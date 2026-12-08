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
    this.selected = const Color(0xCCFFD34E),
    this.lastMove = const Color(0x80FFD34E),
    this.check = const Color(0xFFEF4059),
    this.legalMove = const Color(0xFF27BB79),
    this.hint = const Color(0xAA2695F0),
    this.border = const Color(0xFFB9B3DE),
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
  final Color legalMove;
  final Color hint;
  final Color border;

  /// Outline of the square under a dragged piece.
  final Color dragTarget;

  Color labelOn(bool lightSquare) => lightSquare ? darkSquare : this.lightSquare;

  static const classic = BoardTheme(
    id: 'classic',
    name: 'Classic',
    lightSquare: AppColors.cream,
    darkSquare: AppColors.purple,
    pieceSet: 'classic',
  );

  static const all = <BoardTheme>[classic];

  static BoardTheme byId(String? id) =>
      all.firstWhere((t) => t.id == id, orElse: () => classic);
}
