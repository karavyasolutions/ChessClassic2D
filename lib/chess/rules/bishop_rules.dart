import 'package:bishop/bishop.dart' as b;

import '../models/board_position.dart';
import '../models/chess_move.dart';
import '../models/game_outcome.dart';
import '../models/piece.dart';
import '../models/square.dart';
import 'chess_rules.dart';
import 'draw_rules.dart';

/// [ChessRules] backed by the `bishop` package (MIT licence).
///
/// Bishop supplies legal move generation (castling, en passant, promotion,
/// pins and check), SAN and FEN. Game endings are decided here from those
/// facts plus [DrawRules], so they follow FIDE exactly.
class BishopRules implements ChessRules {
  const BishopRules();

  @override
  RulesGame newGame({String? fen}) {
    final start = fen?.trim() ?? BoardPosition.startFen;
    _checkFenShape(start);
    final b.Game game;
    try {
      game = b.Game(variant: b.Variant.standard(), fen: start);
    } catch (e) {
      throw FormatException('Invalid FEN ($e): $start');
    }
    // The side that just moved can't still be in check.
    if (game.kingAttacked(game.turn.opponent)) {
      throw FormatException('Side not to move is in check: $start');
    }
    return _BishopGame(game, start);
  }

  /// Rejects positions bishop would accept but chess doesn't allow.
  static void _checkFenShape(String fen) {
    final fields = fen.split(RegExp(r'\s+'));
    if (fields.length < 4 || fields.length > 6) {
      throw FormatException('FEN needs 4 to 6 fields: $fen');
    }
    final board = BoardPosition.fromFen(fen); // Validates the placement.
    for (final side in Side.values) {
      final kings = board.pieces.values.where((p) => p.kind == PieceKind.king && p.side == side);
      if (kings.length != 1) throw FormatException('${side.label} needs exactly one king: $fen');
    }
    final pawnOnEdge = board.pieces.entries.any(
      (e) => e.value.kind == PieceKind.pawn && (e.key.rank == 0 || e.key.rank == 7),
    );
    if (pawnOnEdge) throw FormatException('Pawn on first or last rank: $fen');
    if (fields[1] != 'w' && fields[1] != 'b') throw FormatException('Bad side to move: $fen');
    if (!RegExp(r'^(-|K?Q?k?q?)$').hasMatch(fields[2]) || fields[2].isEmpty) {
      throw FormatException('Bad castling field: $fen');
    }
    if (fields[3] != '-') Square.parse(fields[3]);
  }
}

class _BishopGame implements RulesGame {
  _BishopGame(this._game, this.startFen) {
    _refresh();
    _keys.add(_currentKey());
  }

  final b.Game _game;

  @override
  final String startFen;

  final List<MoveRecord> _history = [];

  /// Repetition keys of every position reached, start position first.
  final List<String> _keys = [];

  late String _fen;
  late BoardPosition _board;
  late Side _turn;
  late bool _inCheck;
  late Map<ChessMove, b.Move> _moves;
  late List<ChessMove> _legalMoves;

  @override
  String get fen => _fen;

  @override
  BoardPosition get board => _board;

  @override
  Side get turn => _turn;

  @override
  bool get inCheck => _inCheck;

  @override
  List<ChessMove> get legalMoves => outcome == null ? _legalMoves : const [];

  @override
  List<MoveRecord> get history => List.unmodifiable(_history);

  @override
  GameOutcome? get outcome {
    // Checkmate and stalemate first: a mate delivered on the 100th half-move
    // still wins (FIDE 9.3).
    if (_legalMoves.isEmpty) {
      return _inCheck
          ? GameOutcome.win(_turn.opposite, GameEndReason.checkmate)
          : const GameOutcome.draw(GameEndReason.stalemate);
    }
    if (DrawRules.isInsufficientMaterial(_board)) {
      return const GameOutcome.draw(GameEndReason.insufficientMaterial);
    }
    final current = _keys.last;
    if (_keys.where((k) => k == current).length >= DrawRules.repetitionCount) {
      return const GameOutcome.draw(GameEndReason.threefoldRepetition);
    }
    if (DrawRules.halfMoveClock(_fen) >= DrawRules.fiftyMoveHalfMoves) {
      return const GameOutcome.draw(GameEndReason.fiftyMoveRule);
    }
    return null;
  }

  @override
  MoveRecord? play(ChessMove move) {
    if (outcome != null) return null;
    final bishopMove = _moves[move];
    if (bishopMove == null) return null;

    final piece = _board[move.from]!;
    final san = _game.toSan(bishopMove);
    final isCastling = piece.kind == PieceKind.king && (move.to.file - move.from.file).abs() == 2;
    final isEnPassant =
        piece.kind == PieceKind.pawn && move.from.file != move.to.file && _board[move.to] == null;
    final capturedOn = isEnPassant
        ? Square(move.to.file, move.from.rank)
        : (_board[move.to] != null ? move.to : null);
    final captured = capturedOn == null ? null : _board[capturedOn];

    if (!_game.makeMove(bishopMove)) return null;
    _refresh();
    _keys.add(_currentKey());

    final record = MoveRecord(
      move: move,
      san: san,
      piece: piece,
      captured: captured,
      capturedOn: capturedOn,
      isCastling: isCastling,
      isEnPassant: isEnPassant,
      givesCheck: _inCheck,
      givesMate: _inCheck && _legalMoves.isEmpty,
      fenAfter: _fen,
    );
    _history.add(record);
    return record;
  }

  @override
  String? sanOf(ChessMove move) {
    final bishopMove = _moves[move];
    return bishopMove == null ? null : _game.toSan(bishopMove);
  }

  @override
  MoveRecord? undo() {
    if (_history.isEmpty) return null;
    _game.undo();
    _keys.removeLast();
    _refresh();
    return _history.removeLast();
  }

  void _refresh() {
    _fen = _game.fen;
    _board = BoardPosition.fromFen(_fen);
    _turn = _game.turn == b.Bishop.white ? Side.white : Side.black;
    _inCheck = _game.inCheck;
    _moves = {
      for (final m in _game.generateLegalMoves()) ChessMove.parse(_game.toAlgebraic(m)): m,
    };
    _legalMoves = List.unmodifiable(_moves.keys);
  }

  String _currentKey() {
    final fields = _fen.split(' ');
    final epTarget = fields.length > 3 && fields[3] != '-' ? Square.parse(fields[3]) : null;
    final epPossible = epTarget != null &&
        _legalMoves.any((m) => m.to == epTarget && _board[m.from]?.kind == PieceKind.pawn);
    return DrawRules.repetitionKey(_fen, enPassantPossible: epPossible);
  }
}
