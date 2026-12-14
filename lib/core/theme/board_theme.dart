import 'package:flutter/widgets.dart';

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

  /// Smooth coffee and cream squares in a simple espresso frame.
  static const coffee = BoardTheme(
    id: 'coffee',
    name: 'Coffee',
    lightSquare: Color(0xFFE7C99A),
    darkSquare: Color(0xFF75452B),
    pieceSet: 'staunton',
    frame: Color(0xFF3A1E0E),
    frameWidth: 0.04,
    radius: 8,
    glow: Color(0x00FFFFFF),
    selected: Color(0x99E9BD61),
    lastMove: Color(0x80FFD16A),
    legalMove: Color(0x66401F0C),
    hint: Color(0x99D98549),
    coordinateColor: Color(0xFFFFE8BC),
  );

  static const all = <BoardTheme>[walnut, coffee, tournament];

  static const defaultTheme = walnut;

  static BoardTheme byId(String? id) => all.firstWhere((t) => t.id == id, orElse: () => defaultTheme);
}
