import 'package:flutter_application_chess/chess/chess_logic.dart';
import 'package:flutter_test/flutter_test.dart';

/// Counts every legal move sequence to the given depth. The expected numbers
/// are the standard "perft" results that every correct chess move generator
/// must match, so they catch mistakes in castling, en passant, promotion,
/// pins and checks.
int perft(ChessPosition position, int depth) {
  final moves = position.legalMoves();
  if (depth == 1) return moves.length;
  var total = 0;
  for (final m in moves) {
    total += perft(position.play(m), depth - 1);
  }
  return total;
}

ChessGame playUci(List<String> moves, [String? fen]) {
  final game = ChessGame(fen == null ? null : ChessPosition.fromFen(fen));
  for (final uci in moves) {
    final move = game.position.moveFromUci(uci);
    expect(move, isNotNull, reason: '$uci should be legal');
    expect(game.play(move!), isTrue);
  }
  return game;
}

void main() {
  group('perft (move generation)', () {
    test('starting position', () {
      final p = ChessPosition.initial();
      expect(perft(p, 1), 20);
      expect(perft(p, 2), 400);
      expect(perft(p, 3), 8902);
    });

    test('"Kiwipete": castling, pins, en passant, promotions', () {
      final p = ChessPosition.fromFen(
          'r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1');
      expect(perft(p, 1), 48);
      expect(perft(p, 2), 2039);
      expect(perft(p, 3), 97862);
    });

    test('endgame with en passant pins', () {
      final p = ChessPosition.fromFen('8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1');
      expect(perft(p, 1), 14);
      expect(perft(p, 2), 191);
      expect(perft(p, 3), 2812);
      expect(perft(p, 4), 43238);
    });

    test('promotions and checks', () {
      final p = ChessPosition.fromFen(
          'r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1');
      expect(perft(p, 1), 6);
      expect(perft(p, 2), 264);
      expect(perft(p, 3), 9467);
    });

    test('position 5', () {
      final p = ChessPosition.fromFen(
          'rnbq1k1r/pp1Pbppp/2p5/8/2B5/8/PPP1NnPP/RNBQK2R w KQ - 1 8');
      expect(perft(p, 1), 44);
      expect(perft(p, 2), 1486);
      expect(perft(p, 3), 62379);
    });
  });

  group('special moves', () {
    test('en passant captures the pawn beside it', () {
      final game = playUci(['e2e4', 'a7a6', 'e4e5', 'd7d5', 'e5d6']);
      expect(game.position.pieceAt(3, 3), isNull, reason: 'd5 pawn is gone');
      expect(game.position.pieceAt(2, 3), const Piece(PieceType.pawn, true));
      expect(game.capturedPieces(white: false),
          [const Piece(PieceType.pawn, false)]);
    });

    test('promotion offers all four pieces', () {
      final p = ChessPosition.fromFen('8/P7/8/8/8/8/8/K6k w - - 0 1');
      final promos =
          p.legalMovesFrom(1, 0).map((m) => m.promotion).toSet();
      expect(promos, promotionChoices.toSet());
      final after = p.play(p.moveFromUci('a7a8n')!);
      expect(after.pieceAt(0, 0), const Piece(PieceType.knight, true));
    });

    test('castling moves the rook and is blocked through check', () {
      const fen = 'r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1';
      final p = ChessPosition.fromFen(fen);
      expect(p.moveFromUci('e1g1'), isNotNull);
      expect(p.moveFromUci('e1c1'), isNotNull);
      final after = p.play(p.moveFromUci('e1g1')!);
      expect(after.pieceAt(7, 5), const Piece(PieceType.rook, true));
      expect(after.pieceAt(7, 7), isNull);

      // A black rook on f8 attacks f1, so White can't castle kingside
      final blocked =
          ChessPosition.fromFen('r3kr2/8/8/8/8/8/8/R3K2R w KQq - 0 1');
      expect(blocked.moveFromUci('e1g1'), isNull);
      expect(blocked.moveFromUci('e1c1'), isNotNull);
    });

    test('FEN round trip', () {
      final game = playUci(['e2e4']);
      expect(game.position.toFen(),
          'rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq e3 0 1');
      expect(ChessPosition.fromFen(ChessPosition.startFen).toFen(),
          ChessPosition.startFen);
    });
  });

  group('game results', () {
    test("fool's mate is checkmate for Black", () {
      final game = playUci(['f2f3', 'e7e5', 'g2g4', 'd8h4']);
      expect(game.result?.outcome, GameOutcome.checkmate);
      expect(game.result?.whiteWins, isFalse);
    });

    test('stalemate is a draw', () {
      final game = ChessGame(ChessPosition.fromFen('7k/5Q2/6K1/8/8/8/8/8 b - - 0 1'));
      expect(game.result?.outcome, GameOutcome.stalemate);
      expect(game.result?.isDraw, isTrue);
    });

    test('insufficient material', () {
      expect(ChessPosition.fromFen('8/8/8/8/8/8/8/K6k w - - 0 1')
          .hasInsufficientMaterial, isTrue);
      expect(ChessPosition.fromFen('8/8/8/8/8/8/8/KB5k w - - 0 1')
          .hasInsufficientMaterial, isTrue);
      expect(ChessPosition.fromFen('8/8/8/8/8/8/8/KR5k w - - 0 1')
          .hasInsufficientMaterial, isFalse);
    });

    test('threefold repetition', () {
      final shuffle = ['g1f3', 'g8f6', 'f3g1', 'f6g8'];
      final game = playUci([...shuffle]);
      expect(game.result, isNull, reason: 'only twice so far');
      for (final uci in shuffle) {
        game.play(game.position.moveFromUci(uci)!);
      }
      expect(game.result?.outcome, GameOutcome.threefoldRepetition);
    });

    test('50-move rule', () {
      final game = ChessGame(
          ChessPosition.fromFen('8/8/8/8/8/8/R7/K6k w - - 99 80'));
      game.play(game.position.moveFromUci('a2b2')!);
      expect(game.result?.outcome, GameOutcome.fiftyMoveRule);
    });

    test('undo restores the position and clears a resignation', () {
      final game = playUci(['e2e4', 'e7e5']);
      game.resign(white: true);
      expect(game.result?.outcome, GameOutcome.resignation);
      expect(game.undo(), isTrue);
      expect(game.result, isNull);
      expect(game.position.whiteToMove, isFalse);
      expect(game.moves.length, 1);
    });
  });
}
