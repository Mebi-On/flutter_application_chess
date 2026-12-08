import 'package:flutter/material.dart';
import 'package:flutter_application_chess/chess/chess_logic.dart';
import 'package:flutter_application_chess/theme/app_theme.dart';

/// Asset path for a piece. The classic style tints the black images, so it
/// always uses black-*.png; the modern style uses white-*.png for White.
String pieceImagePath(Piece piece) {
  final colour = piece.isWhite && !BoardStyle.classicPieces ? 'white' : 'black';
  return 'lib/images/$colour-${piece.type.name}.png';
}

class PieceImage extends StatelessWidget {
  final Piece piece;

  /// Overrides the classic tint (used for captured pieces).
  final Color? tint;

  const PieceImage({super.key, required this.piece, this.tint});

  @override
  Widget build(BuildContext context) {
    final Color? colour = BoardStyle.classicPieces
        ? tint ?? (piece.isWhite ? Colors.white : Colors.black)
        : null;
    return Image.asset(
      pieceImagePath(piece),
      fit: BoxFit.contain,
      color: colour,
      filterQuality: FilterQuality.medium,
    );
  }
}
