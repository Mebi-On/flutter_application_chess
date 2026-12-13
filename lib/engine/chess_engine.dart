import 'dart:async';

import 'package:flutter/foundation.dart';
// Picks the engine code for this platform: native (phones, macOS),
// browser (WebAssembly), or a stub that reports "not available".
import 'package:flutter_application_chess/engine/engine_platform_stub.dart'
    if (dart.library.io) 'package:flutter_application_chess/engine/engine_platform_io.dart'
    if (dart.library.js_interop) 'package:flutter_application_chess/engine/engine_platform_web.dart'
    as platform;
import 'package:flutter_application_chess/engine/uci_connection.dart';
import 'package:flutter_application_chess/values/constants.dart';

export 'package:flutter_application_chess/engine/uci_connection.dart'
    show EngineUnavailable, UciConnection;

/// Memory Stockfish may use for its search table, in MB. Set explicitly so
/// the engine's memory use is fixed and small on every platform.
const int engineHashMb = 16;

/// The app's single Stockfish. It starts the first time it's needed and
/// stays running while the app is open (the phone package only allows one
/// engine at a time, so it's never stopped and restarted between games).
/// If it stops or stops answering, the next request starts a fresh one.
class ChessEngine {
  ChessEngine._(this._open, this._unavailableReason);

  /// An engine that talks to [open]'s connection instead of the real
  /// Stockfish. For tests.
  @visibleForTesting
  ChessEngine.withConnection(
    Future<UciConnection> Function() open, {
    String? Function()? unavailableReason,
  }) : this._(open, unavailableReason ?? () => null);

  /// The engine the app uses. Tests can replace it.
  static ChessEngine instance = ChessEngine._(
    platform.openEngineConnection,
    platform.engineUnavailableReason,
  );

  final Future<UciConnection> Function() _open;
  final String? Function() _unavailableReason;

  /// Why the computer can't play on this device, or null if it can.
  String? get unavailableReason => _unavailableReason();

  bool get isAvailable => unavailableReason == null;

  Future<UciConnection>? _starting;
  UciConnection? _current;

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
    final connection = await _open();
    _current = connection;
    // If this engine ever stops, forget it so the next request starts a new
    // one (one listener per engine, removed when its output ends)
    connection.lines.listen(null, onDone: () => _forget(connection));

    final uciOk = _waitFor(connection, (line) => line.trim() == 'uciok');
    connection.send('uci');
    await uciOk;
    connection.send('setoption name Hash value $engineHashMb');
    final ready = _waitFor(connection, (line) => line.trim() == 'readyok');
    connection.send('isready');
    await ready;
    return connection;
  }

  /// Drops [connection] (if it's still the current one) so the next request
  /// starts a fresh engine.
  void _forget(UciConnection connection, {bool close = false}) {
    if (!identical(_current, connection)) return;
    _current = null;
    _starting = null;
    if (close) {
      try {
        connection.close();
      } catch (_) {
        // Already gone
      }
    }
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
  /// The listener is always removed: on a match, a timeout or the end of
  /// the engine's output.
  Future<String> _waitFor(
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
      // A stuck engine might still answer later and confuse the next
      // search, so stop it; the next request starts a fresh one
      _forget(connection, close: true);
      throw const EngineUnavailable("Stockfish didn't respond in time.");
    });
  }
}
