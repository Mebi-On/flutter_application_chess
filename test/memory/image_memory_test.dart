// "Heavy images" checks from the memory checklist. This app has no network
// images or long image lists; its images are the 12 piece pictures and the
// logo. These tests make sure none of them takes much memory once decoded.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_application_chess/engine/chess_engine.dart';
import 'package:flutter_application_chess/home.dart';
import 'package:flutter_application_chess/settings/app_settings.dart';
import 'package:flutter_application_chess/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

/// Width and height from a PNG file's header.
(int, int) pngSize(File file) {
  final bytes = file.readAsBytesSync();
  final data = ByteData.sublistView(bytes);
  return (data.getUint32(16), data.getUint32(20));
}

const logoFile =
    'chess_piece_king_on_transparent_background__by_prussiaart_dcpnfcn-fullview.png';

void main() {
  test('piece images are small (at most 256x256, under 256 KB decoded)', () {
    final pieces = Directory('lib/images')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.png') && !f.path.endsWith(logoFile))
        .toList();
    expect(pieces, hasLength(12));

    for (final file in pieces) {
      final (width, height) = pngSize(file);
      expect(width, lessThanOrEqualTo(256), reason: file.path);
      expect(height, lessThanOrEqualTo(256), reason: file.path);
      expect(width * height * 4, lessThan(256 * 1024), reason: file.path);
    }
  });

  test('the logo is decoded at the size it is shown, not 900x900', () {
    // Largest the logo is ever shown: radius 130 on a 3x phone screen
    final big = logoImage(130, 3) as ResizeImage;
    expect(big.width, lessThanOrEqualTo(900));
    // Smallest: radius 48 on a 1x screen
    final small = logoImage(48, 1) as ResizeImage;
    expect(small.width, 128);
    expect(small.width! * small.height! * 4, lessThan(100 * 1024),
        reason: 'about 64 KB instead of 3.2 MB');
  });

  test('resizing a window reuses the same decoded logo', () {
    // Sizes are rounded to steps of 128 px, so small changes in window size
    // don't fill the image cache with near-identical copies
    final sizes = <int>{
      for (var radius = 48.0; radius <= 130; radius += 0.5)
        (logoImage(radius, 2) as ResizeImage).width!,
    };
    expect(sizes.length, lessThanOrEqualTo(4));
  });

  testWidgets('the start screen uses the resized logo', (tester) async {
    final originalEngine = ChessEngine.instance;
    final originalSettings = AppSettings.instance;
    final settings = AppSettings.forTesting();
    ChessEngine.instance =
        ChessEngine.withConnection(() async => FakeEngineConnection());
    AppSettings.instance = settings;
    addTearDown(() {
      ChessEngine.instance = originalEngine;
      AppSettings.instance = originalSettings;
      settings.dispose();
    });

    await tester.pumpWidget(
        MaterialApp(theme: AppTheme.dark, home: const HomeScreen()));
    final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar));
    expect(avatar.backgroundImage, isA<ResizeImage>());
  });
}
