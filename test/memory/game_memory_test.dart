// The game keeps every position so moves can be undone and repetitions
// counted. These tests check that this history only ever holds the moves
// actually played, and that undone or finished games are freed.
import 'dart:math';

import 'package:flutter_application_chess/chess/chess_logic.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leak_tracker/leak_tracker.dart';

/// Plays random legal moves until the game ends or [maxMoves] is reached.
ChessGame playRandomGame(Random random, {int maxMoves = 300}) {
  final game = ChessGame();
  while (!game.isOver && game.moves.length < maxMoves) {
    final moves = game.position.legalMoves();
    game.play(moves[random.nextInt(moves.length)]);
  }
  return game;
}

void main() {
  test('history holds exactly one position per move played', () {
    final random = Random(42);
    for (var i = 0; i < 20; i++) {
      final game = playRandomGame(random);
      expect(game.positionCount, game.moves.length + 1);
    }
  });

  test('undoing every move empties the history', () {
    final game = playRandomGame(Random(7));
    expect(game.moves, isNotEmpty);
    while (game.undo()) {}
    expect(game.positionCount, 1);
    expect(game.moves, isEmpty);
    expect(game.capturedPieces(white: true), isEmpty);
    expect(game.capturedPieces(white: false), isEmpty);
  });

  test('undone positions and finished games are freed from memory', () async {
    final game = ChessGame();
    game.play(game.position.moveFromUci('e2e4')!);
    final undone = WeakReference(game.position);
    game.undo();

    WeakReference<ChessGame> finishedGame() =>
        WeakReference(playRandomGame(Random(1)));
    final finished = finishedGame();

    await forceGC(fullGcCycles: 3);
    expect(undone.target, isNull, reason: 'undone position still in memory');
    expect(finished.target, isNull, reason: 'old game still in memory');
  });
}
