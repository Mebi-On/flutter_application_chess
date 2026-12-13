// The rules of chess, written in plain Dart with no Flutter imports, so it
// can be unit tested and shared by the board screen and the Stockfish code.
//
// Coordinates: board[row][col]. Row 0 is Black's back rank (rank 8),
// row 7 is White's back rank (rank 1), col 0 is the a-file.

enum PieceType { pawn, knight, bishop, rook, queen, king }

/// Pieces a pawn can promote to, strongest first.
const List<PieceType> promotionChoices = [
  PieceType.queen,
  PieceType.rook,
  PieceType.bishop,
  PieceType.knight,
];

const Map<PieceType, String> _pieceLetters = {
  PieceType.pawn: 'p',
  PieceType.knight: 'n',
  PieceType.bishop: 'b',
  PieceType.rook: 'r',
  PieceType.queen: 'q',
  PieceType.king: 'k',
};

class Piece {
  final PieceType type;
  final bool isWhite;

  const Piece(this.type, this.isWhite);

  /// FEN letter: uppercase for White, lowercase for Black.
  String get fenChar {
    final letter = _pieceLetters[type]!;
    return isWhite ? letter.toUpperCase() : letter;
  }

  @override
  bool operator ==(Object other) =>
      other is Piece && other.type == type && other.isWhite == isWhite;

  @override
  int get hashCode => Object.hash(type, isWhite);

  @override
  String toString() => fenChar;
}

class Move {
  final int fromRow;
  final int fromCol;
  final int toRow;
  final int toCol;

  /// The piece a pawn turns into, or null if this isn't a promotion.
  final PieceType? promotion;

  const Move(this.fromRow, this.fromCol, this.toRow, this.toCol,
      {this.promotion});

  bool get isPromotion => promotion != null;

  /// UCI notation used by Stockfish, e.g. "e2e4" or "e7e8q".
  String toUci() {
    final promo = promotion == null ? '' : _pieceLetters[promotion]!;
    return '${squareName(fromRow, fromCol)}${squareName(toRow, toCol)}$promo';
  }

  @override
  bool operator ==(Object other) =>
      other is Move &&
      other.fromRow == fromRow &&
      other.fromCol == fromCol &&
      other.toRow == toRow &&
      other.toCol == toCol &&
      other.promotion == promotion;

  @override
  int get hashCode => Object.hash(fromRow, fromCol, toRow, toCol, promotion);

  @override
  String toString() => toUci();
}

/// "e4" style name for a square.
String squareName(int row, int col) =>
    '${String.fromCharCode(97 + col)}${8 - row}';

const List<(int, int)> _knightOffsets = [
  (-2, -1), (-2, 1), (2, -1), (2, 1), (-1, -2), (-1, 2), (1, -2), (1, 2),
];
const List<(int, int)> _kingOffsets = [
  (-1, -1), (-1, 0), (-1, 1), (0, -1), (0, 1), (1, -1), (1, 0), (1, 1),
];
const List<(int, int)> _rookDirections = [(-1, 0), (1, 0), (0, -1), (0, 1)];
const List<(int, int)> _bishopDirections = [(-1, -1), (-1, 1), (1, -1), (1, 1)];

/// One position on the board, plus everything needed to know which moves
/// are legal: whose turn it is, castling rights, en passant and move counters.
/// Positions never change; playing a move returns a new position.
class ChessPosition {
  static const String startFen =
      'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';

  final List<List<Piece?>> _board;
  final bool whiteToMove;
  final bool whiteCanCastleKingSide;
  final bool whiteCanCastleQueenSide;
  final bool blackCanCastleKingSide;
  final bool blackCanCastleQueenSide;

  /// The square a pawn just skipped over with a double step (the square an
  /// en passant capture lands on), or null.
  final int? enPassantRow;
  final int? enPassantCol;

  /// Half-moves since the last capture or pawn move (for the 50-move rule).
  final int halfmoveClock;
  final int fullmoveNumber;

  List<Move>? _legalMovesCache;

  ChessPosition._(
    this._board,
    this.whiteToMove,
    this.whiteCanCastleKingSide,
    this.whiteCanCastleQueenSide,
    this.blackCanCastleKingSide,
    this.blackCanCastleQueenSide,
    this.enPassantRow,
    this.enPassantCol,
    this.halfmoveClock,
    this.fullmoveNumber,
  );

  factory ChessPosition.initial() => ChessPosition.fromFen(startFen);

  factory ChessPosition.fromFen(String fen) {
    final parts = fen.trim().split(RegExp(r'\s+'));
    final rows = parts[0].split('/');
    if (rows.length != 8) throw FormatException('Bad FEN: $fen');

    final board = List.generate(8, (_) => List<Piece?>.filled(8, null));
    final types = {for (final e in _pieceLetters.entries) e.value: e.key};
    for (var r = 0; r < 8; r++) {
      var c = 0;
      for (final ch in rows[r].split('')) {
        final emptyCount = int.tryParse(ch);
        if (emptyCount != null) {
          c += emptyCount;
          continue;
        }
        final type = types[ch.toLowerCase()];
        if (type == null || c > 7) throw FormatException('Bad FEN: $fen');
        board[r][c] = Piece(type, ch != ch.toLowerCase());
        c++;
      }
    }

    final side = parts.length > 1 ? parts[1] : 'w';
    final castling = parts.length > 2 ? parts[2] : '-';
    final ep = parts.length > 3 ? parts[3] : '-';
    int? epRow;
    int? epCol;
    if (ep != '-' && ep.length == 2) {
      epCol = ep.codeUnitAt(0) - 97;
      epRow = 8 - int.parse(ep[1]);
    }

    return ChessPosition._(
      board,
      side == 'w',
      castling.contains('K'),
      castling.contains('Q'),
      castling.contains('k'),
      castling.contains('q'),
      epRow,
      epCol,
      parts.length > 4 ? int.tryParse(parts[4]) ?? 0 : 0,
      parts.length > 5 ? int.tryParse(parts[5]) ?? 1 : 1,
    );
  }

  static bool inBoard(int row, int col) =>
      row >= 0 && row < 8 && col >= 0 && col < 8;

  Piece? pieceAt(int row, int col) => _board[row][col];

  /// Where the king of this colour stands.
  (int, int)? kingSquare(bool white) {
    for (var r = 0; r < 8; r++) {
      for (var c = 0; c < 8; c++) {
        final p = _board[r][c];
        if (p != null && p.type == PieceType.king && p.isWhite == white) {
          return (r, c);
        }
      }
    }
    return null;
  }

  /// Is this square attacked by any piece of the given colour?
  bool isSquareAttacked(int row, int col, bool byWhite) {
    bool isAttacker(int r, int c, Set<PieceType> types) {
      final p = _board[r][c];
      return p != null && p.isWhite == byWhite && types.contains(p.type);
    }

    // Pawns: a white pawn attacks the row above it, so it stands one row below
    final pawnRow = byWhite ? row + 1 : row - 1;
    for (final dc in const [-1, 1]) {
      if (inBoard(pawnRow, col + dc) &&
          isAttacker(pawnRow, col + dc, const {PieceType.pawn})) {
        return true;
      }
    }

    for (final (dr, dc) in _knightOffsets) {
      if (inBoard(row + dr, col + dc) &&
          isAttacker(row + dr, col + dc, const {PieceType.knight})) {
        return true;
      }
    }

    for (final (dr, dc) in _kingOffsets) {
      if (inBoard(row + dr, col + dc) &&
          isAttacker(row + dr, col + dc, const {PieceType.king})) {
        return true;
      }
    }

    bool slidingAttack(List<(int, int)> directions, Set<PieceType> types) {
      for (final (dr, dc) in directions) {
        var r = row + dr;
        var c = col + dc;
        while (inBoard(r, c)) {
          if (_board[r][c] != null) {
            if (isAttacker(r, c, types)) return true;
            break;
          }
          r += dr;
          c += dc;
        }
      }
      return false;
    }

    return slidingAttack(
            _rookDirections, const {PieceType.rook, PieceType.queen}) ||
        slidingAttack(
            _bishopDirections, const {PieceType.bishop, PieceType.queen});
  }

  bool isInCheck(bool white) {
    final king = kingSquare(white);
    if (king == null) return false;
    return isSquareAttacked(king.$1, king.$2, !white);
  }

  bool get sideToMoveInCheck => isInCheck(whiteToMove);

  /// Every legal move for the side to move.
  List<Move> legalMoves() {
    return _legalMovesCache ??= [
      for (var r = 0; r < 8; r++)
        for (var c = 0; c < 8; c++) ...legalMovesFrom(r, c),
    ];
  }

  /// Legal moves for the piece on this square (empty if it isn't the
  /// side to move's piece). A move is legal if it doesn't leave your own
  /// king in check.
  List<Move> legalMovesFrom(int row, int col) {
    final piece = _board[row][col];
    if (piece == null || piece.isWhite != whiteToMove) return const [];
    return _pseudoLegalMoves(row, col, piece)
        .where((m) => !play(m).isInCheck(piece.isWhite))
        .toList();
  }

  /// Finds the legal move matching a UCI string such as "e2e4" or "e7e8q".
  Move? moveFromUci(String uci) {
    final text = uci.trim().toLowerCase();
    for (final m in legalMoves()) {
      if (m.toUci() == text) return m;
    }
    return null;
  }

  /// The piece a move captures, including a pawn taken en passant.
  Piece? capturedPiece(Move m) {
    final target = _board[m.toRow][m.toCol];
    if (target != null) return target;
    final mover = _board[m.fromRow][m.fromCol];
    if (mover != null &&
        mover.type == PieceType.pawn &&
        m.fromCol != m.toCol) {
      return Piece(PieceType.pawn, !mover.isWhite); // en passant
    }
    return null;
  }

  List<Move> _pseudoLegalMoves(int row, int col, Piece piece) {
    final moves = <Move>[];

    void addIfEmptyOrEnemy(int r, int c) {
      if (!inBoard(r, c)) return;
      final target = _board[r][c];
      if (target == null || target.isWhite != piece.isWhite) {
        moves.add(Move(row, col, r, c));
      }
    }

    void slide(List<(int, int)> directions) {
      for (final (dr, dc) in directions) {
        var r = row + dr;
        var c = col + dc;
        while (inBoard(r, c)) {
          final target = _board[r][c];
          if (target == null) {
            moves.add(Move(row, col, r, c));
          } else {
            if (target.isWhite != piece.isWhite) {
              moves.add(Move(row, col, r, c));
            }
            break;
          }
          r += dr;
          c += dc;
        }
      }
    }

    switch (piece.type) {
      case PieceType.pawn:
        final dir = piece.isWhite ? -1 : 1;
        final startRow = piece.isWhite ? 6 : 1;
        final lastRow = piece.isWhite ? 0 : 7;

        void addPawnMove(int r, int c) {
          if (r == lastRow) {
            for (final type in promotionChoices) {
              moves.add(Move(row, col, r, c, promotion: type));
            }
          } else {
            moves.add(Move(row, col, r, c));
          }
        }

        // One step forward, and two from the starting row
        if (inBoard(row + dir, col) && _board[row + dir][col] == null) {
          addPawnMove(row + dir, col);
          if (row == startRow && _board[row + 2 * dir][col] == null) {
            moves.add(Move(row, col, row + 2 * dir, col));
          }
        }

        // Diagonal captures, including en passant
        for (final dc in const [-1, 1]) {
          final r = row + dir;
          final c = col + dc;
          if (!inBoard(r, c)) continue;
          final target = _board[r][c];
          if (target != null && target.isWhite != piece.isWhite) {
            addPawnMove(r, c);
          } else if (target == null &&
              r == enPassantRow &&
              c == enPassantCol) {
            moves.add(Move(row, col, r, c));
          }
        }

      case PieceType.knight:
        for (final (dr, dc) in _knightOffsets) {
          addIfEmptyOrEnemy(row + dr, col + dc);
        }

      case PieceType.bishop:
        slide(_bishopDirections);

      case PieceType.rook:
        slide(_rookDirections);

      case PieceType.queen:
        slide(_rookDirections);
        slide(_bishopDirections);

      case PieceType.king:
        for (final (dr, dc) in _kingOffsets) {
          addIfEmptyOrEnemy(row + dr, col + dc);
        }
        _addCastlingMoves(row, col, piece, moves);
    }

    return moves;
  }

  void _addCastlingMoves(int row, int col, Piece king, List<Move> moves) {
    final home = king.isWhite ? 7 : 0;
    if (row != home || col != 4) return;

    final kingSide =
        king.isWhite ? whiteCanCastleKingSide : blackCanCastleKingSide;
    final queenSide =
        king.isWhite ? whiteCanCastleQueenSide : blackCanCastleQueenSide;
    if (!kingSide && !queenSide) return;

    final enemy = !king.isWhite;
    // You can't castle out of check
    if (isSquareAttacked(home, 4, enemy)) return;

    bool ownRookOn(int c) {
      final p = _board[home][c];
      return p != null && p.type == PieceType.rook && p.isWhite == king.isWhite;
    }

    // Kingside: f and g empty, and the king doesn't pass through check on f.
    // (The landing square g is checked by legalMovesFrom.)
    if (kingSide &&
        ownRookOn(7) &&
        _board[home][5] == null &&
        _board[home][6] == null &&
        !isSquareAttacked(home, 5, enemy)) {
      moves.add(Move(home, 4, home, 6));
    }

    // Queenside: b, c and d empty, and the king doesn't pass through check on d
    if (queenSide &&
        ownRookOn(0) &&
        _board[home][1] == null &&
        _board[home][2] == null &&
        _board[home][3] == null &&
        !isSquareAttacked(home, 3, enemy)) {
      moves.add(Move(home, 4, home, 2));
    }
  }

  /// Plays a move and returns the new position. The move should come from
  /// [legalMoves]; it isn't checked again here.
  ChessPosition play(Move m) {
    final board = [for (final row in _board) List<Piece?>.of(row)];
    final piece = board[m.fromRow][m.fromCol]!;
    final target = board[m.toRow][m.toCol];
    final isPawn = piece.type == PieceType.pawn;
    final isEnPassant = isPawn && m.fromCol != m.toCol && target == null;

    var wK = whiteCanCastleKingSide;
    var wQ = whiteCanCastleQueenSide;
    var bK = blackCanCastleKingSide;
    var bQ = blackCanCastleQueenSide;

    // En passant: the captured pawn is beside us, not on the landing square
    if (isEnPassant) {
      board[m.fromRow][m.toCol] = null;
    }

    // Castling: the king moves two squares, so bring the rook across too
    if (piece.type == PieceType.king && (m.toCol - m.fromCol).abs() == 2) {
      final rookFrom = m.toCol == 6 ? 7 : 0;
      final rookTo = m.toCol == 6 ? 5 : 3;
      board[m.fromRow][rookTo] = board[m.fromRow][rookFrom];
      board[m.fromRow][rookFrom] = null;
    }

    board[m.toRow][m.toCol] =
        m.promotion != null ? Piece(m.promotion!, piece.isWhite) : piece;
    board[m.fromRow][m.fromCol] = null;

    // Castling rights: lost when the king moves, or when anything moves
    // from or onto a rook's starting corner (the rook moved or was captured)
    if (piece.type == PieceType.king) {
      if (piece.isWhite) {
        wK = false;
        wQ = false;
      } else {
        bK = false;
        bQ = false;
      }
    }
    void cornerTouched(int r, int c) {
      if (r == 7 && c == 7) wK = false;
      if (r == 7 && c == 0) wQ = false;
      if (r == 0 && c == 7) bK = false;
      if (r == 0 && c == 0) bQ = false;
    }

    cornerTouched(m.fromRow, m.fromCol);
    cornerTouched(m.toRow, m.toCol);

    // A double pawn step makes en passant possible on the next move
    int? epRow;
    int? epCol;
    if (isPawn && (m.toRow - m.fromRow).abs() == 2) {
      epRow = (m.fromRow + m.toRow) ~/ 2;
      epCol = m.fromCol;
    }

    final resetsClock = isPawn || target != null;
    return ChessPosition._(
      board,
      !whiteToMove,
      wK,
      wQ,
      bK,
      bQ,
      epRow,
      epCol,
      resetsClock ? 0 : halfmoveClock + 1,
      whiteToMove ? fullmoveNumber : fullmoveNumber + 1,
    );
  }

  /// Not enough pieces left for either side to checkmate:
  /// king vs king, king + one bishop or knight vs king, or only bishops
  /// that all stand on the same square colour.
  bool get hasInsufficientMaterial {
    final minors = <(PieceType, bool)>[]; // type, on a light square
    for (var r = 0; r < 8; r++) {
      for (var c = 0; c < 8; c++) {
        final p = _board[r][c];
        if (p == null || p.type == PieceType.king) continue;
        if (p.type == PieceType.pawn ||
            p.type == PieceType.rook ||
            p.type == PieceType.queen) {
          return false;
        }
        minors.add((p.type, (r + c) % 2 == 0));
      }
    }
    if (minors.length <= 1) return true;
    if (minors.every((m) => m.$1 == PieceType.bishop)) {
      final firstColour = minors.first.$2;
      return minors.every((m) => m.$2 == firstColour);
    }
    return false;
  }

  String _placementFen() {
    final buffer = StringBuffer();
    for (var r = 0; r < 8; r++) {
      var empty = 0;
      for (var c = 0; c < 8; c++) {
        final p = _board[r][c];
        if (p == null) {
          empty++;
        } else {
          if (empty > 0) buffer.write(empty);
          empty = 0;
          buffer.write(p.fenChar);
        }
      }
      if (empty > 0) buffer.write(empty);
      if (r < 7) buffer.write('/');
    }
    return buffer.toString();
  }

  String _castlingFen() {
    final s = '${whiteCanCastleKingSide ? 'K' : ''}'
        '${whiteCanCastleQueenSide ? 'Q' : ''}'
        '${blackCanCastleKingSide ? 'k' : ''}'
        '${blackCanCastleQueenSide ? 'q' : ''}';
    return s.isEmpty ? '-' : s;
  }

  String _enPassantFen() => enPassantRow == null
      ? '-'
      : squareName(enPassantRow!, enPassantCol!);

  bool get _enPassantCapturePossible =>
      enPassantRow != null &&
      legalMoves().any((m) =>
          m.toRow == enPassantRow &&
          m.toCol == enPassantCol &&
          pieceAt(m.fromRow, m.fromCol)!.type == PieceType.pawn);

  /// Full FEN string, the format Stockfish reads.
  String toFen() => '${_placementFen()} ${whiteToMove ? 'w' : 'b'} '
      '${_castlingFen()} ${_enPassantFen()} $halfmoveClock $fullmoveNumber';

  /// Identifies a position for the threefold-repetition rule: same pieces,
  /// same side to move, same castling rights and same en passant chance.
  String get repetitionKey => '${_placementFen()} ${whiteToMove ? 'w' : 'b'} '
      '${_castlingFen()} ${_enPassantCapturePossible ? _enPassantFen() : '-'}';
}

enum GameOutcome {
  checkmate,
  resignation,
  stalemate,
  insufficientMaterial,
  fiftyMoveRule,
  threefoldRepetition,
}

class GameResult {
  final GameOutcome outcome;

  /// true if White won, false if Black won, null for a draw.
  final bool? whiteWins;

  const GameResult(this.outcome, this.whiteWins);

  bool get isDraw => whiteWins == null;

  String get description {
    final winner = whiteWins == true ? 'White' : 'Black';
    final loser = whiteWins == true ? 'Black' : 'White';
    return switch (outcome) {
      GameOutcome.checkmate => 'Checkmate! $winner wins',
      GameOutcome.resignation => '$loser resigned. $winner wins',
      GameOutcome.stalemate => "Stalemate. It's a draw",
      GameOutcome.insufficientMaterial =>
        'Draw: not enough pieces left to checkmate',
      GameOutcome.fiftyMoveRule =>
        'Draw: 50 moves without a capture or pawn move',
      GameOutcome.threefoldRepetition =>
        'Draw: the same position came up three times',
    };
  }
}

/// A whole game: the list of positions so far, so moves can be undone and
/// repetitions counted, plus captured pieces and the result once it's over.
class ChessGame {
  final List<ChessPosition> _positions;
  final List<Move> _moves = [];
  final List<Piece?> _captured = [];
  bool? _resignedSideIsWhite;
  GameResult? _result;

  ChessGame([ChessPosition? start])
      : _positions = [start ?? ChessPosition.initial()] {
    _updateResult();
  }

  ChessPosition get position => _positions.last;

  /// How many positions are kept (one per move played, plus the start).
  /// Used by tests to check the history doesn't grow on its own.
  int get positionCount => _positions.length;
  List<Move> get moves => List.unmodifiable(_moves);
  Move? get lastMove => _moves.isEmpty ? null : _moves.last;
  GameResult? get result => _result;
  bool get isOver => _result != null;

  /// Pieces of this colour that have been captured so far.
  List<Piece> capturedPieces({required bool white}) => [
        for (final p in _captured)
          if (p != null && p.isWhite == white) p
      ];

  /// Plays a move if it's legal and the game isn't over. Returns whether
  /// the move was played.
  bool play(Move move) {
    if (isOver || !position.legalMoves().contains(move)) return false;
    _captured.add(position.capturedPiece(move));
    _moves.add(move);
    _positions.add(position.play(move));
    _updateResult();
    return true;
  }

  /// Takes back the last move. Also cancels a resignation.
  bool undo() {
    if (_moves.isEmpty) return false;
    _resignedSideIsWhite = null;
    _moves.removeLast();
    _captured.removeLast();
    _positions.removeLast();
    _updateResult();
    return true;
  }

  void resign({required bool white}) {
    if (isOver) return;
    _resignedSideIsWhite = white;
    _updateResult();
  }

  void _updateResult() {
    _result = _computeResult();
  }

  GameResult? _computeResult() {
    final resigned = _resignedSideIsWhite;
    if (resigned != null) {
      return GameResult(GameOutcome.resignation, !resigned);
    }

    final pos = position;
    if (pos.legalMoves().isEmpty) {
      return pos.sideToMoveInCheck
          ? GameResult(GameOutcome.checkmate, !pos.whiteToMove)
          : const GameResult(GameOutcome.stalemate, null);
    }
    if (pos.hasInsufficientMaterial) {
      return const GameResult(GameOutcome.insufficientMaterial, null);
    }
    if (pos.halfmoveClock >= 100) {
      return const GameResult(GameOutcome.fiftyMoveRule, null);
    }
    final key = pos.repetitionKey;
    if (_positions.where((p) => p.repetitionKey == key).length >= 3) {
      return const GameResult(GameOutcome.threefoldRepetition, null);
    }
    return null;
  }
}
