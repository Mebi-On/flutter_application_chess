import 'package:flutter/material.dart';
import 'package:flutter_application_chess/Components/piece_image.dart';
import 'package:flutter_application_chess/chess/chess_logic.dart';
import 'package:flutter_application_chess/theme/app_theme.dart';

/// Asks which piece a pawn should become. Returns null if dismissed.
Future<PieceType?> showPromotionDialog(BuildContext context, bool isWhite) {
  return showDialog<PieceType>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Promote pawn to'),
      content: Wrap(
        alignment: WrapAlignment.center,
        children: [
          for (final type in promotionChoices)
            Padding(
              padding: const EdgeInsets.all(4),
              child: Material(
                color: AppColors.lightSquare,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => Navigator.pop(dialogContext, type),
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: SizedBox(
                      width: 52,
                      height: 52,
                      child: PieceImage(piece: Piece(type, isWhite)),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
