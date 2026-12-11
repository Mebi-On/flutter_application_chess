import 'package:flutter/material.dart';
import 'package:flutter_application_chess/Components/piece_image.dart';
import 'package:flutter_application_chess/chess/chess_logic.dart';

/// A row of captured pieces, sized to fit the board's width.
class CapturedPieces extends StatelessWidget {
  final List<Piece> pieces;
  final double width;

  const CapturedPieces({super.key, required this.pieces, required this.width});

  @override
  Widget build(BuildContext context) {
    // A side can lose at most 15 pieces, so 16 per row always fits one row
    final pieceSize = width / 16;
    return SizedBox(
      width: width,
      height: pieceSize,
      child: Row(
        children: [
          for (final piece in pieces)
            SizedBox(
              width: pieceSize,
              height: pieceSize,
              // Captured pieces are drawn in grey, like the original
              child: PieceImage(
                piece: piece,
                tint: piece.isWhite ? Colors.grey[400] : Colors.grey[700],
              ),
            ),
        ],
      ),
    );
  }
}
