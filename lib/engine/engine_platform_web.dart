// Used in the browser. Runs the WebAssembly build of Stockfish (the files in
// web/stockfish/, from the stockfish.js project) in a Web Worker on the
// player's own device. No server is involved, so once the site has loaded
// it plays offline too.
import 'dart:async';
import 'dart:js_interop';

import 'package:flutter_application_chess/engine/uci_connection.dart';
import 'package:web/web.dart' as web;

/// Path relative to the site's base URL. The matching .wasm file must sit
/// next to it.
const _engineScript = 'stockfish/stockfish-19-lite-single.js';

/// Every current browser can run it, so it's always available.
String? engineUnavailableReason() => null;

Future<UciConnection> openEngineConnection() async =>
    _WorkerConnection(web.Worker(_engineScript.toJS));

class _WorkerConnection extends UciConnection {
  final web.Worker _worker;
  final StreamController<String> _lines = StreamController<String>.broadcast();
  String _stoppedMessage = 'Stockfish stopped unexpectedly.';

  _WorkerConnection(this._worker) {
    _worker.onmessage = ((web.MessageEvent event) {
      // Engine output arrives as text; anything else (such as download
      // progress) is ignored
      final data = event.data.dartify();
      if (data is! String) return;
      for (final line in data.split('\n')) {
        if (line.trim().isNotEmpty) _lines.add(line);
      }
    }).toJS;

    _worker.onerror = ((web.Event _) {
      _stoppedMessage = "Stockfish couldn't load. Check that the "
          'stockfish folder was uploaded with the site.';
      _lines.close(); // anything waiting for a reply gets the message above
    }).toJS;
  }

  @override
  Stream<String> get lines => _lines.stream;

  @override
  String get stoppedMessage => _stoppedMessage;

  @override
  void send(String command) => _worker.postMessage(command.toJS);

  @override
  void close() {
    send('quit');
    _worker.terminate();
    _lines.close();
  }
}
