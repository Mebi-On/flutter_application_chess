import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_application_chess/Components/dead_piece.dart';
import 'package:flutter_application_chess/Components/promotion_dialog.dart';
import 'package:flutter_application_chess/Components/square.dart';
import 'package:flutter_application_chess/chess/chess_logic.dart';
import 'package:flutter_application_chess/engine/chess_engine.dart';
import 'package:flutter_application_chess/settings/app_settings.dart';
import 'package:flutter_application_chess/theme/app_theme.dart';
import 'package:flutter_application_chess/values/constants.dart';

/// The game screen: board, captured pieces, status line and controls.
class GameScreen extends StatefulWidget {
  final bool vsComputer;

  const GameScreen({super.key, this.vsComputer = false});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late ChessGame game;

  /// Board is shown from Black's side when true.
  bool flipped = false;

  /// Which colour the person plays against the computer.
  bool humanIsWhite = true;

  int? selectedRow;
  int? selectedCol;
  List<Move> selectedMoves = [];

  bool _gameOverShown = false;

  /// True while Stockfish is working out its move.
  bool _engineThinking = false;

  /// Set when Stockfish fails; shown with a Retry button.
  String? _engineError;

  /// Increases whenever the game changes under the engine (new game, undo,
  /// resign), so a reply for an old position is ignored.
  int _searchId = 0;

  @override
  void initState() {
    super.initState();
    _resetState();
    // setState isn't allowed during initState, so start the engine after
    // the first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _startComputerGame();
    });
  }

  @override
  void dispose() {
    // Ignore any move the computer is still working on. (This screen owns
    // no controllers, timers or stream subscriptions that need closing:
    // the engine is shared by the whole app and cleans up after itself.)
    _searchId++;
    super.dispose();
  }

  /// Puts everything back to the start of a new game (no setState).
  void _resetState() {
    game = ChessGame();
    _clearSelection();
    _gameOverShown = false;
    _searchId++;
    _engineThinking = false;
    _engineError = null;

    // Your colour comes from Settings; Random is picked fresh every game.
    // Playing Black starts with the board flipped so you're at the bottom.
    if (widget.vsComputer) {
      humanIsWhite = switch (AppSettings.instance.playerColor) {
        PlayerColor.white => true,
        PlayerColor.black => false,
        PlayerColor.random => Random().nextBool(),
      };
    } else {
      humanIsWhite = true;
    }
    flipped = !humanIsWhite;
  }

  void _newGame() {
    setState(_resetState);
    _startComputerGame();
  }

  /// Against the computer: reset Stockfish, and let it open if it's White.
  void _startComputerGame() {
    if (!widget.vsComputer) return;
    ChessEngine.instance.newGame().catchError((Object e) {
      if (mounted) setState(() => _engineError = '$e');
    });
    _computerMoveIfItsTurn();
  }

  /// Asks Stockfish for a move when it's the computer's turn.
  Future<void> _computerMoveIfItsTurn() async {
    if (!widget.vsComputer || game.isOver || _humansTurn) return;

    final searchId = ++_searchId;
    setState(() {
      _engineThinking = true;
      _engineError = null;
    });

    try {
      final uci = await ChessEngine.instance
          .bestMove(game.position.toFen(), AppSettings.instance.difficulty);
      if (!mounted || searchId != _searchId) return; // the game moved on

      final move = uci == null ? null : game.position.moveFromUci(uci);
      if (move == null) {
        throw EngineUnavailable('Stockfish sent a move the board rejected: $uci');
      }
      setState(() {
        _engineThinking = false;
        game.play(move);
        _clearSelection();
      });
      _afterMove();
    } catch (e) {
      if (!mounted || searchId != _searchId) return;
      setState(() {
        _engineThinking = false;
        _engineError = '$e';
      });
    }
  }

  void _clearSelection() {
    selectedRow = null;
    selectedCol = null;
    selectedMoves = [];
  }

  /// Against the computer you can only move on your own turn.
  bool get _humansTurn =>
      !widget.vsComputer || game.position.whiteToMove == humanIsWhite;

  // ---------------------------------------------------------------- moves

  Future<void> _onSquareTap(int row, int col) async {
    if (game.isOver || !_humansTurn) return;
    final position = game.position;

    // Tapped one of the highlighted squares: make the move
    final matching = selectedMoves
        .where((m) => m.toRow == row && m.toCol == col)
        .toList();
    if (matching.isNotEmpty) {
      var move = matching.first;
      if (move.isPromotion) {
        final choice = await showPromotionDialog(context, position.whiteToMove);
        if (choice == null || !mounted) return; // dialog dismissed
        move = matching.firstWhere((m) => m.promotion == choice);
      }
      _playMove(move);
      return;
    }

    // Otherwise select your own piece, or clear the selection
    final piece = position.pieceAt(row, col);
    setState(() {
      final alreadySelected = row == selectedRow && col == selectedCol;
      if (piece != null &&
          piece.isWhite == position.whiteToMove &&
          !alreadySelected) {
        selectedRow = row;
        selectedCol = col;
        selectedMoves = position.legalMovesFrom(row, col);
      } else {
        _clearSelection();
      }
    });
  }

  void _playMove(Move move) {
    setState(() {
      game.play(move);
      _clearSelection();
    });
    _afterMove();
  }

  void _afterMove() {
    if (game.isOver) {
      _showGameOver();
    } else {
      _computerMoveIfItsTurn();
    }
  }

  // ------------------------------------------------------------- controls

  Future<void> _confirmNewGame() async {
    if (game.moves.isNotEmpty && !game.isOver) {
      final ok = await _confirm(
          'Start a new game?', 'The current game will be lost.', 'New game');
      if (!ok) return;
    }
    if (mounted) _newGame();
  }

  Future<void> _resign() async {
    if (game.isOver) return;
    final ok =
        await _confirm('Resign?', 'This ends the game as a loss.', 'Resign');
    if (!ok || !mounted) return;
    setState(() {
      _searchId++; // ignore any move the computer is still working on
      _engineThinking = false;
      // Against the computer you resign; against a friend, whoever's turn it is
      game.resign(
          white: widget.vsComputer ? humanIsWhite : game.position.whiteToMove);
      _clearSelection();
    });
    _showGameOver();
  }

  bool get _canUndo {
    if (game.result?.outcome == GameOutcome.resignation) return false;
    // Against the computer there must be at least one of your moves to undo
    final minimumMoves = widget.vsComputer && !humanIsWhite ? 2 : 1;
    return game.moves.length >= minimumMoves;
  }

  void _undo() {
    if (!_canUndo) return;
    setState(() {
      _searchId++; // ignore any move the computer is still working on
      _engineThinking = false;
      _engineError = null;
      if (widget.vsComputer) {
        // Take back the computer's reply and your move, so it's your turn
        do {
          game.undo();
        } while (game.moves.isNotEmpty &&
            game.position.whiteToMove != humanIsWhite);
      } else {
        game.undo();
      }
      _clearSelection();
      _gameOverShown = false;
    });
  }

  void _flip() => setState(() => flipped = !flipped);

  void _backToMenu() => Navigator.pop(context);

  Future<bool> _confirm(String title, String message, String action) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void _showGameOver() {
    final result = game.result;
    if (result == null || _gameOverShown) return;
    _gameOverShown = true;

    // Show it after the current frame so the final move is drawn first
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(result.isDraw ? 'Draw' : 'Game over'),
          content: Text(result.description),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _backToMenu();
              },
              child: const Text('Back Home'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _newGame();
              },
              child: const Text('Play Again'),
            ),
          ],
        ),
      );
    });
  }

  // ------------------------------------------------------------------- UI

  String _statusText() {
    final result = game.result;
    if (result != null) return result.description;

    final position = game.position;
    final check = position.sideToMoveInCheck ? '  ·  Check!' : '';
    if (widget.vsComputer) {
      return '${_engineThinking ? 'Stockfish is thinking…' : 'Your move'}$check';
    }
    return '${position.whiteToMove ? 'White' : 'Black'} to move$check';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(widget.vsComputer
            ? 'vs Stockfish · ${AppSettings.instance.difficulty.label}'
            : 'Two players'),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // The board is the biggest square that fits once the captured
            // rows (boardSize / 16 each), status line and controls are in.
            const padding = 12.0;
            const statusHeight = 36.0;
            const controlsHeight = 64.0;
            final availableWidth = constraints.maxWidth - padding * 2;
            final availableHeight = constraints.maxHeight -
                padding * 2 -
                statusHeight -
                controlsHeight;
            final boardSize =
                max(0.0, min(availableWidth, availableHeight / (1 + 2 / 16)));
            final controlsWidth = min(availableWidth, max(boardSize, 360.0));

            final bottomIsWhite = !flipped;
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(padding),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Pieces captured by the player at the top
                    CapturedPieces(
                      pieces: game.capturedPieces(white: bottomIsWhite),
                      width: boardSize,
                    ),
                    _buildBoard(boardSize),
                    // Pieces captured by the player at the bottom
                    CapturedPieces(
                      pieces: game.capturedPieces(white: !bottomIsWhite),
                      width: boardSize,
                    ),
                    SizedBox(
                      height: statusHeight,
                      width: controlsWidth,
                      child: Center(child: _buildStatus()),
                    ),
                    SizedBox(
                      width: controlsWidth,
                      height: controlsHeight,
                      child: _buildControls(),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildStatus() {
    final error = _engineError;
    if (error != null) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: Text(
              error,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.check, fontSize: 13),
            ),
          ),
          TextButton(
            onPressed: () {
              setState(() => _engineError = null);
              _computerMoveIfItsTurn();
            },
            child: const Text('Retry'),
          ),
        ],
      );
    }

    final inCheck = game.position.sideToMoveInCheck && !game.isOver;
    return Text(
      _statusText(),
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: inCheck ? AppColors.check : Colors.white,
      ),
    );
  }

  Widget _buildBoard(double boardSize) {
    final position = game.position;
    final lastMove = game.lastMove;
    final inCheck = position.sideToMoveInCheck;

    return SizedBox(
      width: boardSize,
      height: boardSize,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: GridView.builder(
          padding: EdgeInsets.zero,
          itemCount: 64,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 8),
          itemBuilder: (context, index) {
            // Screen position -> board square (reversed when flipped)
            final displayRow = index ~/ 8;
            final displayCol = index % 8;
            final row = flipped ? 7 - displayRow : displayRow;
            final col = flipped ? 7 - displayCol : displayCol;

            final piece = position.pieceAt(row, col);
            final isLastMove = lastMove != null &&
                ((lastMove.fromRow == row && lastMove.fromCol == col) ||
                    (lastMove.toRow == row && lastMove.toCol == col));

            return Square(
              isLight: (row + col) % 2 == 0,
              piece: piece,
              isSelected: row == selectedRow && col == selectedCol,
              isValidMove:
                  selectedMoves.any((m) => m.toRow == row && m.toCol == col),
              showHint: AppSettings.instance.showMoveHints,
              isLastMove: isLastMove,
              isCheckedKing: inCheck &&
                  piece != null &&
                  piece.type == PieceType.king &&
                  piece.isWhite == position.whiteToMove,
              rankLabel: displayCol == 0 ? '${8 - row}' : null,
              fileLabel:
                  displayRow == 7 ? String.fromCharCode(97 + col) : null,
              onTap: () => _onSquareTap(row, col),
            );
          },
        ),
      ),
    );
  }

  Widget _buildControls() {
    return Row(
      children: [
        _ControlButton(
            icon: Icons.add_circle_outline,
            label: 'New game',
            onPressed: _confirmNewGame),
        _ControlButton(
            icon: Icons.flag_outlined,
            label: 'Resign',
            onPressed: game.isOver ? null : _resign),
        _ControlButton(
            icon: Icons.undo,
            label: 'Undo',
            onPressed: _canUndo ? _undo : null),
        _ControlButton(icon: Icons.swap_vert, label: 'Flip', onPressed: _flip),
        _ControlButton(
            icon: Icons.home_outlined, label: 'Menu', onPressed: _backToMenu),
      ],
    );
  }
}

class _ControlButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  const _ControlButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white30,
          padding: const EdgeInsets.symmetric(vertical: 6),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon),
            const SizedBox(height: 4),
            Text(label,
                style: const TextStyle(fontSize: 12),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}
