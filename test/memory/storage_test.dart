// Storage checks from the memory checklist:
// - saved data can't grow without limit
// - a full device doesn't crash or freeze the app, and the player is told
// - unreadable storage falls back to the defaults
import 'package:flutter/material.dart';
import 'package:flutter_application_chess/settings/app_settings.dart';
import 'package:flutter_application_chess/settings_screen.dart';
import 'package:flutter_application_chess/theme/app_theme.dart';
import 'package:flutter_application_chess/values/constants.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

void main() {
  test('1000 changes still store only the same three small values', () async {
    final store = MemorySettingsStore();
    final settings = AppSettings.forTesting();
    await settings.load(store: store);

    for (var i = 0; i < 1000; i++) {
      settings.playerColor = PlayerColor.values[i % 3];
      settings.difficulty = GameDifficulty.values[i % 3];
      settings.showMoveHints = i.isEven;
    }
    await settings.lastSave;

    expect(store.values.keys, unorderedEquals(AppSettings.allKeys));
    expect(store.values[AppSettings.colorKey], PlayerColor.values[999 % 3].name);
    expect(store.values[AppSettings.hintsKey], false);
    final totalBytes =
        store.values.values.fold<int>(0, (sum, v) => sum + '$v'.length);
    expect(totalBytes, lessThan(100));
    settings.dispose();
  });

  test("a full device doesn't crash; the change still applies", () async {
    final store = MemorySettingsStore(full: true);
    final settings = AppSettings.forTesting();
    await settings.load(store: store);

    settings.difficulty = GameDifficulty.hard; // the save fails
    await settings.lastSave;

    expect(settings.difficulty, GameDifficulty.hard);
    expect(settings.saveProblem, contains('full'));

    // Once there's space again, the next save works and the message clears
    store.full = false;
    settings.difficulty = GameDifficulty.easy;
    await settings.lastSave;
    expect(settings.saveProblem, isNull);
    expect(store.values[AppSettings.difficultyKey], 'easy');
    settings.dispose();
  });

  test('unreadable storage falls back to the defaults', () async {
    final settings = AppSettings.forTesting();
    await settings.load(store: MemorySettingsStore(unreadable: true));

    expect(settings.playerColor, PlayerColor.white);
    expect(settings.difficulty, GameDifficulty.medium);
    expect(settings.showMoveHints, isTrue);
    settings.dispose();
  });

  testWidgets('the Settings screen tells the player when saving fails',
      (tester) async {
    final original = AppSettings.instance;
    final settings = AppSettings.forTesting();
    AppSettings.instance = settings;
    addTearDown(() {
      AppSettings.instance = original;
      settings.dispose();
    });
    await settings.load(store: MemorySettingsStore(full: true));

    await tester.pumpWidget(
        MaterialApp(theme: AppTheme.dark, home: const SettingsScreen()));
    expect(find.textContaining("Couldn't save"), findsNothing);

    await tester.tap(find.text('Hard'));
    await tester.pumpAndSettle();

    expect(find.textContaining("Couldn't save"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
