// Used on Android, iOS and desktop.
// - Android and iOS run Stockfish through the `stockfish` package.
// - macOS runs the Stockfish program copied into the app by the Xcode build
//   (see scripts/get_stockfish_macos.sh).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_application_chess/engine/uci_connection.dart';
import 'package:stockfish/stockfish.dart';

String get _macOsEnginePath =>
    '${File(Platform.resolvedExecutable).parent.path}/stockfish';

/// Why the engine can't run on this device, or null if it can.
String? engineUnavailableReason() {
  if (Platform.isAndroid || Platform.isIOS) return null;
  if (Platform.isMacOS) {
    return File(_macOsEnginePath).existsSync()
        ? null
        : "Stockfish isn't set up for macOS yet. Run "
            'scripts/get_stockfish_macos.sh, then rebuild the app.';
  }
  return 'The computer opponent works on Android, iOS and macOS.';
}

Future<UciConnection> openEngineConnection() async {
  final reason = engineUnavailableReason();
  if (reason != null) throw EngineUnavailable(reason);
  if (Platform.isMacOS) return _ProcessConnection.start(_macOsEnginePath);
  return _PackageConnection.start();
}

/// Stockfish built into the app by the `stockfish` package (phones).
class _PackageConnection implements UciConnection {
  final Stockfish _stockfish;

  _PackageConnection(this._stockfish);

  static Future<UciConnection> start() async {
    final stockfish =
        await stockfishAsync().timeout(const Duration(seconds: 20));
    return _PackageConnection(stockfish);
  }

  @override
  Stream<String> get lines => _stockfish.stdout;

  @override
  void send(String command) => _stockfish.stdin = command;

  @override
  void close() => _stockfish.dispose();
}

/// Stockfish running as a separate program (macOS).
class _ProcessConnection implements UciConnection {
  final Process _process;
  final Stream<String> _lines;

  _ProcessConnection(this._process)
      : _lines = _process.stdout
            .transform(utf8.decoder)
            .transform(const LineSplitter())
            .asBroadcastStream();

  static Future<UciConnection> start(String path) async {
    final process = await Process.start(path, const []);
    process.stderr.drain<void>(); // ignore, but don't let it fill up
    return _ProcessConnection(process);
  }

  @override
  Stream<String> get lines => _lines;

  @override
  void send(String command) => _process.stdin.writeln(command);

  @override
  void close() => send('quit');
}
