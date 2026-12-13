import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_application_chess/board.dart';
import 'package:flutter_application_chess/engine/chess_engine.dart';
import 'package:flutter_application_chess/settings/app_settings.dart';
import 'package:flutter_application_chess/settings_screen.dart';
import 'package:flutter_application_chess/values/constants.dart';

const _logoAsset =
    'lib/images/chess_piece_king_on_transparent_background__by_prussiaart_dcpnfcn-fullview.png';

/// The logo file is 900x900 (about 3 MB once decoded), but it's shown at
/// most 260 points wide. Decoding it at the size it's shown keeps it small
/// in memory. The size is rounded up to a step of 128 pixels so resizing a
/// window doesn't fill the image cache with many slightly different copies.
ImageProvider logoImage(double radius, double devicePixelRatio) {
  const step = 128;
  final pixels = (radius * 2 * devicePixelRatio).ceil();
  final size = min(900, ((pixels + step - 1) ~/ step) * step);
  return ResizeImage(const AssetImage(_logoAsset), width: size, height: size);
}

/// The start screen: logo plus the three main buttons.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _openGame(BuildContext context, {required bool vsComputer}) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => GameScreen(vsComputer: vsComputer)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final logoRadius =
        (min(screen.width, screen.height) * 0.2).clamp(48.0, 130.0).toDouble();
    final textTheme = Theme.of(context).textTheme;
    final engineProblem = ChessEngine.instance.unavailableReason;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: logoRadius,
                    backgroundColor: Colors.white,
                    backgroundImage: logoImage(
                        logoRadius, MediaQuery.devicePixelRatioOf(context)),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Flutter Chess',
                    style: textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Play the computer or a friend',
                    style: textTheme.bodyMedium?.copyWith(color: Colors.white60),
                  ),
                  const SizedBox(height: 36),
                  _MenuButton(
                    icon: Icons.computer,
                    label: 'Play vs Computer',
                    onPressed: engineProblem == null
                        ? () => _openGame(context, vsComputer: true)
                        : null,
                  ),
                  // Why it's disabled, or the saved settings it will use
                  if (engineProblem != null)
                    _ButtonNote(engineProblem)
                  else
                    ListenableBuilder(
                      listenable: AppSettings.instance,
                      builder: (context, _) {
                        final s = AppSettings.instance;
                        final colour = s.playerColor == PlayerColor.random
                            ? 'random colour'
                            : 'you play ${s.playerColor.label}';
                        return _ButtonNote('${s.difficulty.label} · $colour');
                      },
                    ),
                  const SizedBox(height: 12),
                  _MenuButton(
                    icon: Icons.people_alt_outlined,
                    label: 'Play vs Friend',
                    onPressed: () => _openGame(context, vsComputer: false),
                  ),
                  const SizedBox(height: 12),
                  _MenuButton(
                    icon: Icons.settings_outlined,
                    label: 'Settings',
                    outlined: true,
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SettingsScreen()),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool outlined;

  const _MenuButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    final button = outlined
        ? OutlinedButton.icon(
            onPressed: onPressed, icon: Icon(icon), label: Text(label))
        : FilledButton.icon(
            onPressed: onPressed, icon: Icon(icon), label: Text(label));
    return SizedBox(width: double.infinity, height: 56, child: button);
  }
}

/// Small grey line under a button, e.g. why it's disabled.
class _ButtonNote extends StatelessWidget {
  final String text;

  const _ButtonNote(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.white54, fontSize: 13),
      ),
    );
  }
}
