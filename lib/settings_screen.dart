import 'package:flutter/material.dart';
import 'package:flutter_application_chess/settings/app_settings.dart';
import 'package:flutter_application_chess/values/constants.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppSettings.instance;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: settings,
          builder: (context, _) => Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  // Shown if a change couldn't be saved (e.g. device full)
                  if (settings.saveProblem != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.warning_amber_rounded,
                              color: Colors.amber),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              settings.saveProblem!,
                              style: const TextStyle(color: Colors.amber),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const _SectionTitle(
                    'Your colour',
                    'Used when you play against the computer',
                  ),
                  SegmentedButton<PlayerColor>(
                    segments: [
                      for (final c in PlayerColor.values)
                        ButtonSegment(value: c, label: Text(c.label)),
                    ],
                    selected: {settings.playerColor},
                    showSelectedIcon: false,
                    onSelectionChanged: (s) => settings.playerColor = s.first,
                  ),
                  const SizedBox(height: 28),
                  const _SectionTitle(
                    'Difficulty',
                    'How strong the computer plays',
                  ),
                  SegmentedButton<GameDifficulty>(
                    segments: [
                      for (final d in GameDifficulty.values)
                        ButtonSegment(value: d, label: Text(d.label)),
                    ],
                    selected: {settings.difficulty},
                    showSelectedIcon: false,
                    onSelectionChanged: (s) => settings.difficulty = s.first,
                  ),
                  const SizedBox(height: 20),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Show legal-move hints'),
                    subtitle: const Text(
                        'Dots and rings on the squares a piece can move to'),
                    value: settings.showMoveHints,
                    onChanged: (v) => settings.showMoveHints = v,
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

class _SectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionTitle(this.title, this.subtitle);

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: textTheme.titleMedium?.copyWith(
                  color: Colors.white, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(subtitle,
              style: textTheme.bodySmall?.copyWith(color: Colors.white60)),
        ],
      ),
    );
  }
}
