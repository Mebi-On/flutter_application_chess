import 'package:flutter/foundation.dart';
import 'package:flutter_application_chess/values/constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Where settings are kept. The app uses shared_preferences; tests use a
/// fake (for example one that acts like a full disk).
abstract class SettingsStore {
  String? getString(String key);
  bool? getBool(String key);

  /// Throws if the value couldn't be saved.
  Future<void> setString(String key, String value);
  Future<void> setBool(String key, bool value);
}

class _SharedPreferencesStore implements SettingsStore {
  final SharedPreferences _prefs;

  _SharedPreferencesStore(this._prefs);

  @override
  String? getString(String key) => _prefs.getString(key);

  @override
  bool? getBool(String key) => _prefs.getBool(key);

  @override
  Future<void> setString(String key, String value) async {
    if (!await _prefs.setString(key, value)) throw SettingsNotSaved(key);
  }

  @override
  Future<void> setBool(String key, bool value) async {
    if (!await _prefs.setBool(key, value)) throw SettingsNotSaved(key);
  }
}

class SettingsNotSaved implements Exception {
  final String key;

  const SettingsNotSaved(this.key);

  @override
  String toString() => 'Could not save the setting "$key"';
}

/// The player's saved settings. Changes are saved straight away and kept
/// after the app is closed. Listen to it to rebuild when something changes.
///
/// Only three small values are ever stored, each under a fixed key that's
/// overwritten, so the saved data can't grow over time.
class AppSettings extends ChangeNotifier {
  AppSettings._();

  /// A fresh copy with default values, for tests.
  @visibleForTesting
  AppSettings.forTesting();

  /// The settings the app uses. Tests can replace it.
  static AppSettings instance = AppSettings._();

  static const colorKey = 'player_color';
  static const difficultyKey = 'difficulty';
  static const hintsKey = 'show_move_hints';

  /// Every key this app saves.
  static const allKeys = [colorKey, difficultyKey, hintsKey];

  SettingsStore? _store;

  PlayerColor _playerColor = PlayerColor.white;
  GameDifficulty _difficulty = GameDifficulty.medium;
  bool _showMoveHints = true;
  String? _saveProblem;
  Future<void> _lastSave = Future.value();

  PlayerColor get playerColor => _playerColor;
  GameDifficulty get difficulty => _difficulty;
  bool get showMoveHints => _showMoveHints;

  /// A message for the player if the last change couldn't be saved (for
  /// example because the device is full), or null. The change still applies
  /// until the app is closed.
  String? get saveProblem => _saveProblem;

  /// Finishes when the most recent change has been saved (or failed).
  @visibleForTesting
  Future<void> get lastSave => _lastSave;

  /// Reads the saved values. Call once before runApp. If storage can't be
  /// read, the defaults are used and the app carries on.
  Future<void> load({SettingsStore? store}) async {
    try {
      final s = store ??
          _SharedPreferencesStore(await SharedPreferences.getInstance());
      _store = s;
      _playerColor =
          _byName(PlayerColor.values, s.getString(colorKey), _playerColor);
      _difficulty = _byName(
          GameDifficulty.values, s.getString(difficultyKey), _difficulty);
      _showMoveHints = s.getBool(hintsKey) ?? _showMoveHints;
    } catch (e) {
      debugPrint('Could not load settings: $e');
    }
    notifyListeners();
  }

  set playerColor(PlayerColor value) {
    _playerColor = value;
    notifyListeners();
    _lastSave = _save((s) => s.setString(colorKey, value.name));
  }

  set difficulty(GameDifficulty value) {
    _difficulty = value;
    notifyListeners();
    _lastSave = _save((s) => s.setString(difficultyKey, value.name));
  }

  set showMoveHints(bool value) {
    _showMoveHints = value;
    notifyListeners();
    _lastSave = _save((s) => s.setBool(hintsKey, value));
  }

  /// Saves in the background. A failure (such as a full disk) never crashes
  /// the app: it's reported through [saveProblem] instead.
  Future<void> _save(Future<void> Function(SettingsStore store) write) async {
    final store = _store;
    if (store == null) return;
    try {
      await write(store);
      if (_saveProblem != null) {
        _saveProblem = null;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Could not save settings: $e');
      _saveProblem = "Couldn't save your settings. Your device may be "
          "full. They'll still apply until you close the app.";
      notifyListeners();
    }
  }

  static T _byName<T extends Enum>(List<T> values, String? name, T fallback) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return fallback;
  }
}
