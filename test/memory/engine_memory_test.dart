// Checks that talking to Stockfish never leaves listeners, timers or
// engines behind (the "StreamSubscription not cancelled" kind of leak).
import 'package:flutter_application_chess/chess/chess_logic.dart';
import 'package:flutter_application_chess/engine/chess_engine.dart';
import 'package:flutter_application_chess/values/constants.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

void main() {
  final startFen = ChessPosition.startFen;

  test('50 searches reuse one engine and leave no listeners behind', () async {
    var opened = 0;
    final connection = FakeEngineConnection();
    final engine = ChessEngine.withConnection(() async {
      opened++;
      return connection;
    });

    await engine.newGame();
    for (var i = 0; i < 50; i++) {
      final move = await engine.bestMove(startFen, GameDifficulty.easy);
      expect(ChessPosition.initial().moveFromUci(move!), isNotNull);
    }

    expect(opened, 1, reason: 'one engine for the whole app');
    expect(connection.searchCount, 50);
    // Only the permanent "has the engine stopped?" listener remains
    expect(connection.listenerCount, 1);
  });

  test("the engine's memory is capped", () async {
    final connection = FakeEngineConnection();
    final engine = ChessEngine.withConnection(() async => connection);
    await engine.newGame();
    expect(connection.sent, contains('setoption name Hash value $engineHashMb'));
    expect(engineHashMb, lessThanOrEqualTo(16));
  });

  test('a crashed engine releases its listeners and is replaced', () async {
    final connections = <FakeEngineConnection>[];
    final engine = ChessEngine.withConnection(() async {
      final c = FakeEngineConnection();
      connections.add(c);
      return c;
    });

    await engine.bestMove(startFen, GameDifficulty.easy);
    connections.first.crash();
    await Future<void>.delayed(Duration.zero);
    expect(connections.first.listenerCount, 0);

    final move = await engine.bestMove(startFen, GameDifficulty.easy);
    expect(move, isNotNull);
    expect(connections, hasLength(2), reason: 'a new engine was started');
  });

  test('a search on a crashing engine fails cleanly instead of hanging',
      () async {
    final connection = FakeEngineConnection(answerSearches: false);
    final engine = ChessEngine.withConnection(() async => connection);
    await engine.newGame();

    final search = engine.bestMove(startFen, GameDifficulty.easy);
    await Future<void>.delayed(Duration.zero);
    connection.crash();

    await expectLater(search, throwsA(isA<EngineUnavailable>()));
    expect(connection.listenerCount, 0);
  });

  // testWidgets runs on a fake clock, so the 15 second timeout passes
  // instantly. It also fails if any timer is still pending at the end.
  testWidgets('a stuck engine times out, is closed and replaced',
      (tester) async {
    final connections = <FakeEngineConnection>[];
    final engine = ChessEngine.withConnection(() async {
      final c = FakeEngineConnection(answerSearches: connections.isNotEmpty);
      connections.add(c);
      return c;
    });

    Object? error;
    engine.bestMove(startFen, GameDifficulty.easy).then((_) {},
        onError: (Object e) {
      error = e;
    });
    await tester.pump();
    await tester.pump(
        Duration(milliseconds: GameDifficulty.easy.moveTimeMs + 15001));

    expect(error, isA<EngineUnavailable>());
    expect(connections.first.closed, isTrue, reason: 'stuck engine stopped');
    expect(connections.first.listenerCount, 0);

    String? move;
    engine.bestMove(startFen, GameDifficulty.easy).then((m) => move = m);
    await tester.pump();
    await tester.pump();
    expect(move, isNotNull);
    expect(connections, hasLength(2));
  });
}
