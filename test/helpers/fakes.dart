import 'dart:async';
import 'dart:io';

import 'package:flutter_application_chess/chess/chess_logic.dart';
import 'package:flutter_application_chess/engine/chess_engine.dart';
import 'package:flutter_application_chess/settings/app_settings.dart';

/// A pretend Stockfish. It answers searches with the first legal move and
/// counts how many listeners are attached to its output, so tests can check
/// that nothing is left listening.
class FakeEngineConnection extends UciConnection {
  FakeEngineConnection({this.answerSearches = true, this.holdSearches = false});

  /// When false, searches are never answered (a stuck engine).
  bool answerSearches;

  /// When true, answers wait until [releaseHeldSearches] is called.
  bool holdSearches;

  final List<String> sent = [];
  int listenerCount = 0;
  bool closed = false;

  String? _fen;
  final List<String> _heldReplies = [];
  final StreamController<String> _output = StreamController<String>.broadcast();

  int get searchCount => sent.where((c) => c.startsWith('go ')).length;

  @override
  Stream<String> get lines => Stream<String>.multi((listener) {
        var active = true;
        listenerCount++;
        void finish() {
          if (active) {
            active = false;
            listenerCount--;
          }
        }

        final subscription = _output.stream.listen(
          listener.add,
          onDone: () {
            finish();
            listener.close();
          },
        );
        listener.onCancel = () {
          finish();
          return subscription.cancel();
        };
      }, isBroadcast: true);

  @override
  void send(String command) {
    if (closed) throw StateError('The fake engine was closed');
    sent.add(command);
    if (command == 'uci') {
      _reply('uciok');
    } else if (command == 'isready') {
      _reply('readyok');
    } else if (command.startsWith('position fen ')) {
      _fen = command.substring('position fen '.length);
    } else if (command.startsWith('go ') && answerSearches) {
      final moves = ChessPosition.fromFen(_fen!).legalMoves();
      final answer =
          moves.isEmpty ? 'bestmove (none)' : 'bestmove ${moves.first.toUci()}';
      if (holdSearches) {
        _heldReplies.add(answer);
      } else {
        _reply(answer);
      }
    }
  }

  void releaseHeldSearches() {
    for (final answer in _heldReplies) {
      _reply(answer);
    }
    _heldReplies.clear();
  }

  /// Pretends the engine crashed: its output just ends.
  void crash() {
    closed = true;
    _output.close();
  }

  @override
  void close() {
    if (closed) return;
    closed = true;
    _output.close();
  }

  // Like a real engine, answers arrive a moment after the command
  void _reply(String line) => scheduleMicrotask(() {
        if (!closed) _output.add(line);
      });
}

/// Settings storage in memory. Set [full] to act like a device with no
/// space left, or [unreadable] to act like storage that can't be read.
class MemorySettingsStore implements SettingsStore {
  MemorySettingsStore({this.full = false, this.unreadable = false});

  bool full;
  bool unreadable;
  final Map<String, Object> values = {};
  int writes = 0;

  @override
  String? getString(String key) {
    if (unreadable) throw const FileSystemException('Cannot read settings');
    return values[key] as String?;
  }

  @override
  bool? getBool(String key) {
    if (unreadable) throw const FileSystemException('Cannot read settings');
    return values[key] as bool?;
  }

  @override
  Future<void> setString(String key, String value) => _write(key, value);

  @override
  Future<void> setBool(String key, bool value) => _write(key, value);

  Future<void> _write(String key, Object value) async {
    writes++;
    if (full) {
      throw const FileSystemException('No space left on device');
    }
    values[key] = value;
  }
}
