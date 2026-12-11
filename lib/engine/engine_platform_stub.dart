// Used on the web, where Stockfish can't run (no dart:io or dart:ffi).
import 'package:flutter_application_chess/engine/uci_connection.dart';

String? engineUnavailableReason() =>
    "The computer opponent isn't available in the browser.";

Future<UciConnection> openEngineConnection() async =>
    throw EngineUnavailable(engineUnavailableReason()!);
