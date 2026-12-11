import 'dart:async';

// Picks the engine code for this platform: native (phones, macOS),
// browser (WebAssembly), or a stub that reports "not available".
import 'package:flutter_application_chess/engine/engine_platform_stub.dart'
    if (dart.library.io) 'package:flutter_application_chess/engine/engine_platform_io.dart'
    if (dart.library.js_interop) 'package:flutter_application_chess/engine/engine_platform_web.dart'
    as platform;
import 'package:flutter_application_chess/engine/uci_connection.dart';
import 'package:flutter_application_chess/values/constants.dart';

export 'package:flutter_application_chess/engine/uci_connection.dart'
    show EngineUnavailable;

/// The app's single Stockfish. It starts the first time it's needed and
/// stays running while the app is open (the phone package only allows one
/// engine at a time, so it's never stopped and restarted between games).
class ChessEngine {
  ChessEngine._();

  static final ChessEngine instance = ChessEngine._();

  /// Why the computer can't play on this device, or null if it can.
  String? get unavailableReason => platform.engineUnavailableReason();

  bool get isAvailable => unavailableReason == null;

  Future<UciConnection>? _starting;

  /// Engine commands run one after another, so the reply to one search can
  /// never be mistaken for the reply to another.
  Future<void> _queue = Future.value();

  Future<T> _enqueue<T>(Future<T> Function() task) {
    final result = _queue.then((_) => task());
    _queue = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<UciConnection> _connect() {
    final existing = _starting;
    if (existing != null) return existing;

    final starting = _startConnection();
    _starting = starting;
    // If starting fails, try again next time instead of failing forever
    starting.then((_) {}, onError: (_) => _starting = null);
    return starting;
  }

  Future<UciConnection> _startConnection() async {
    final connection = await platform.openEngineConnection();
    final uciOk = _waitFor(connection, (line) => line.trim() == 'uciok');
    connection.send('uci');
    await uciOk;
    final ready = _waitFor(connection, (line) => line.trim() == 'readyok');
    connection.send('isready');
    await ready;
    return connection;
  }

  /// Tells Stockfish a new game started, so it forgets the last one.
  Future<void> newGame() => _enqueue(() async {
        final connection = await _connect();
        final ready = _waitFor(connection, (line) => line.trim() == 'readyok');
        connection.send('ucinewgame');
        connection.send('isready');
        await ready;
      });

  /// Asks Stockfish for its move in this position (a FEN string). Returns
  /// the move in UCI form such as "e7e5", or null if it has no move.
  Future<String?> bestMove(String fen, GameDifficulty difficulty) =>
      _enqueue(() async {
        final connection = await _connect();
        connection.send(
            'setoption name Skill Level value ${difficulty.skillLevel}');
        connection.send('position fen $fen');
        final done = _waitFor(
          connection,
          (line) => line.startsWith('bestmove'),
          timeout: Duration(milliseconds: difficulty.moveTimeMs + 15000),
        );
        connection.send('go movetime ${difficulty.moveTimeMs}');

        final parts = (await done).trim().split(RegExp(r'\s+'));
        if (parts.length < 2 || parts[1] == '(none)') return null;
        return parts[1];
      });

  /// Waits for the first line from Stockfish that [matches].
  /// Start waiting *before* sending the command, so the reply isn't missed.
  static Future<String> _waitFor(
    UciConnection connection,
    bool Function(String line) matches, {
    Duration timeout = const Duration(seconds: 20),
  }) {
    final completer = Completer<String>();
    late final StreamSubscription<String> subscription;
    subscription = connection.lines.listen(
      (line) {
        if (!completer.isCompleted && matches(line)) {
          completer.complete(line);
          subscription.cancel();
        }
      },
      onDone: () {
        if (!completer.isCompleted) {
          completer.completeError(EngineUnavailable(connection.stoppedMessage));
        }
      },
    );
    return completer.future.timeout(timeout, onTimeout: () {
      subscription.cancel();
      throw const EngineUnavailable("Stockfish didn't respond in time.");
    });
  }
}
