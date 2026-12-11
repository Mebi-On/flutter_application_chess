/// A running Stockfish that we talk to with UCI text commands.
abstract class UciConnection {
  /// Every line Stockfish prints. Must be a broadcast stream.
  Stream<String> get lines;

  /// Shown if [lines] ends while we're waiting for a reply.
  String get stoppedMessage => 'Stockfish stopped unexpectedly.';

  void send(String command);

  void close();
}

/// Thrown when the engine can't run here or stops responding.
class EngineUnavailable implements Exception {
  final String message;

  const EngineUnavailable(this.message);

  @override
  String toString() => message;
}
