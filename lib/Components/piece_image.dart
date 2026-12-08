import 'package:flutter/material.dart';
import 'package:flutter_application_chess/chess/chess_logic.dart';

/// Asset path for a piece, e.g. lib/images/white-knight.png
String pieceImagePath(Piece piece) =>
    'lib/images/${piece.isWhite ? 'white' : 'black'}-${piece.type.name}.png';

class PieceImage extends StatelessWidget {
  final Piece piece;

  const PieceImage({super.key, required this.piece});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      pieceImagePath(piece),
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
    );
  }
}
