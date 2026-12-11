/// The colour you play against the computer.
enum PlayerColor {
  white('White'),
  black('Black'),
  random('Random');

  final String label;
  const PlayerColor(this.label);
}

/// Computer strength. Change the numbers here to tune the difficulty:
/// [skillLevel] is Stockfish's "Skill Level" (0 = weakest, 20 = full
/// strength) and [moveTimeMs] is how long it thinks per move.
enum GameDifficulty {
  easy('Easy', skillLevel: 1, moveTimeMs: 200),
  medium('Medium', skillLevel: 8, moveTimeMs: 500),
  hard('Hard', skillLevel: 20, moveTimeMs: 1500);

  final String label;
  final int skillLevel;
  final int moveTimeMs;

  const GameDifficulty(this.label,
      {required this.skillLevel, required this.moveTimeMs});
}
