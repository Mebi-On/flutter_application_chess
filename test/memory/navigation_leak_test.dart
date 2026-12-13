// The "navigation loop" test from the memory checklist, automated:
// open each screen, use it, go back, 10 times over, then check that
// - nothing that should be disposed was left undisposed (leak_tracker), and
// - every closed game screen was actually freed from memory (garbage
//   collected), so memory returns to the same baseline instead of climbing.
import 'package:flutter/material.dart';
import 'package:flutter_application_chess/Components/square.dart';
import 'package:flutter_application_chess/board.dart';
import 'package:flutter_application_chess/engine/chess_engine.dart';
import 'package:flutter_application_chess/main.dart';
import 'package:flutter_application_chess/settings/app_settings.dart';
import 'package:flutter_application_chess/settings_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leak_tracker/leak_tracker.dart';
import 'package:leak_tracker_flutter_testing/leak_tracker_flutter_testing.dart';

import '../helpers/fakes.dart';

const rounds = 10;

/// Board squares in screen order (White at the bottom): e2 is index 52.
Finder square(String name) {
  final col = name.codeUnitAt(0) - 97;
  final row = 8 - int.parse(name[1]);
  return find.byType(Square).at(row * 8 + col);
}

Future<void> playMove(WidgetTester tester, String from, String to) async {
  await tester.tap(square(from));
  await tester.pump();
  await tester.tap(square(to));
  await tester.pumpAndSettle();
}

/// A weak reference doesn't keep the screen alive, so once the screen is
/// closed and memory is cleaned up, it should become empty.
WeakReference<State> watchGameScreen(WidgetTester tester) =>
    WeakReference(tester.state(find.byType(GameScreen)));

Future<void> expectAllFreed(
    WidgetTester tester, List<WeakReference<State>> screens) async {
  await tester.runAsync(() => forceGC(fullGcCycles: 3));
  final stillInMemory = screens.where((s) => s.target != null).length;
  expect(stillInMemory, 0,
      reason: '$stillInMemory of ${screens.length} closed game screens '
          'are still in memory (a leak)');
}

void main() {
  // Fail the tests if any disposable object (controllers, notifiers,
  // pictures, ...) is created and never disposed
  LeakTesting.enable();
  LeakTesting.settings = LeakTesting.settings
      .withTracked(allNotDisposed: true)
      .withIgnored(createdByTestHelpers: true);

  late FakeEngineConnection engineConnection;
  final originalEngine = ChessEngine.instance;
  final originalSettings = AppSettings.instance;

  setUp(() {
    final settings = AppSettings.forTesting();
    AppSettings.instance = settings;
    addTearDown(() {
      AppSettings.instance = originalSettings;
      settings.dispose();
    });

    engineConnection = FakeEngineConnection();
    ChessEngine.instance =
        ChessEngine.withConnection(() async => engineConnection);
    addTearDown(() => ChessEngine.instance = originalEngine);
  });

  testWidgets('opening and closing a two-player game $rounds times',
      (tester) async {
    await tester.pumpWidget(const MainApp());
    final closedScreens = <WeakReference<State>>[];

    for (var i = 0; i < rounds; i++) {
      await tester.tap(find.text('Play vs Friend'));
      await tester.pumpAndSettle();
      closedScreens.add(watchGameScreen(tester));

      await playMove(tester, 'e2', 'e4');
      await playMove(tester, 'e7', 'e5');

      await tester.tap(find.text('Menu'));
      await tester.pumpAndSettle();
      expect(find.byType(GameScreen), findsNothing);
    }

    await expectAllFreed(tester, closedScreens);
  });

  testWidgets('opening and closing a computer game $rounds times',
      (tester) async {
    await tester.pumpWidget(const MainApp());
    final closedScreens = <WeakReference<State>>[];

    for (var i = 0; i < rounds; i++) {
      await tester.tap(find.text('Play vs Computer'));
      await tester.pumpAndSettle();
      closedScreens.add(watchGameScreen(tester));

      await playMove(tester, 'e2', 'e4'); // the fake engine replies at once
      expect(find.text('Your move'), findsOneWidget);

      await tester.tap(find.text('Menu'));
      await tester.pumpAndSettle();
    }

    await expectAllFreed(tester, closedScreens);
    // Only the engine's permanent "has it stopped?" listener remains
    expect(engineConnection.listenerCount, 1);
  });

  testWidgets(
      'leaving while the computer is thinking frees the screen and '
      "doesn't crash when the reply arrives", (tester) async {
    engineConnection.holdSearches = true;
    await tester.pumpWidget(const MainApp());
    final closedScreens = <WeakReference<State>>[];

    for (var i = 0; i < rounds; i++) {
      await tester.tap(find.text('Play vs Computer'));
      await tester.pumpAndSettle();
      closedScreens.add(watchGameScreen(tester));

      await playMove(tester, 'd2', 'd4');
      expect(find.text('Stockfish is thinking…'), findsOneWidget);

      await tester.tap(find.text('Menu'));
      await tester.pumpAndSettle();

      // The reply arrives after the screen is gone: it must be ignored
      engineConnection.releaseHeldSearches();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    await expectAllFreed(tester, closedScreens);
    expect(engineConnection.listenerCount, 1);
  });

  testWidgets('opening Settings and changing things $rounds times',
      (tester) async {
    final store = MemorySettingsStore();
    await AppSettings.instance.load(store: store);
    await tester.pumpWidget(const MainApp());

    for (var i = 0; i < rounds; i++) {
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(i.isEven ? 'Black' : 'White'));
      await tester.tap(find.text(i.isEven ? 'Hard' : 'Easy'));
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsNothing);
    }

    // Settings are overwritten in place: still just the same few keys
    expect(store.values.keys, unorderedEquals(AppSettings.allKeys));
  });
}
