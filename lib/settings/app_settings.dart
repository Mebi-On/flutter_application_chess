import 'package:flutter/foundation.dart';
import 'package:flutter_application_chess/values/constants.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The player's saved settings. Changes are saved straight away and kept
/// after the app is closed. Listen to it to rebuild when something changes.
class AppSettings extends ChangeNotifier {
  AppSettings._();

  static final AppSettings instance = AppSettings._();

  static const _colorKey = 'player_color';
  static const _difficultyKey = 'difficulty';
  static const _hintsKey = 'show_move_hints';

  SharedPreferences? _prefs;

  PlayerColor _playerColor = PlayerColor.white;
  GameDifficulty _difficulty = GameDifficulty.medium;
  bool _showMoveHints = true;

  PlayerColor get playerColor => _playerColor;
  GameDifficulty get difficulty => _difficulty;
  bool get showMoveHints => _showMoveHints;

  /// Reads the saved values. Call once before runApp.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _prefs = prefs;
      _playerColor = _byName(
          PlayerColor.values, prefs.getString(_colorKey), _playerColor);
      _difficulty = _byName(
          GameDifficulty.values, prefs.getString(_difficultyKey), _difficulty);
      _showMoveHints = prefs.getBool(_hintsKey) ?? _showMoveHints;
    } catch (e) {
      // If storage isn't available the defaults are used and nothing is saved
      debugPrint('Could not load settings: $e');
    }
    notifyListeners();
  }

  set playerColor(PlayerColor value) {
    _playerColor = value;
    _prefs?.setString(_colorKey, value.name);
    notifyListeners();
  }

  set difficulty(GameDifficulty value) {
    _difficulty = value;
    _prefs?.setString(_difficultyKey, value.name);
    notifyListeners();
  }

  set showMoveHints(bool value) {
    _showMoveHints = value;
    _prefs?.setBool(_hintsKey, value);
    notifyListeners();
  }

  static T _byName<T extends Enum>(List<T> values, String? name, T fallback) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return fallback;
  }
}
