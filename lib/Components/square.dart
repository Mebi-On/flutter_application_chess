import 'package:flutter/material.dart';
import 'package:flutter_application_chess/Components/piece_image.dart';
import 'package:flutter_application_chess/chess/chess_logic.dart';
import 'package:flutter_application_chess/theme/app_theme.dart';

class Square extends StatelessWidget {
  final bool isLight;
  final Piece? piece;
  final bool isSelected;
  final bool isValidMove;
  final bool showHint;
  final bool isLastMove;
  final bool isCheckedKing;

  /// Rank number shown in the top-left corner (left edge squares only).
  final String? rankLabel;

  /// File letter shown in the bottom-right corner (bottom edge squares only).
  final String? fileLabel;
  final VoidCallback? onTap;

  const Square({
    super.key,
    required this.isLight,
    required this.piece,
    required this.isSelected,
    required this.isValidMove,
    required this.showHint,
    required this.isLastMove,
    required this.isCheckedKing,
    this.rankLabel,
    this.fileLabel,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final baseColor = isLight ? AppColors.lightSquare : AppColors.darkSquare;
    final labelColor = isLight ? AppColors.darkSquare : AppColors.lightSquare;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Everything inside the square scales with the square's size
          final size = constraints.maxWidth;
          final labelStyle = TextStyle(
            fontSize: size * 0.18,
            fontWeight: FontWeight.bold,
            color: labelColor,
            height: 1,
          );

          return Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: baseColor),
              if (isLastMove) const ColoredBox(color: AppColors.lastMove),
              if (isSelected) const ColoredBox(color: AppColors.selected),
              if (isCheckedKing)
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(colors: [
                      AppColors.check,
                      AppColors.check.withValues(alpha: 0),
                    ]),
                  ),
                ),
              // Original style: legal moves get a light-green inset
              if (isValidMove && showHint && BoardStyle.classicMoveHints)
                Padding(
                  padding: EdgeInsets.all(size * 0.08),
                  child: const ColoredBox(color: AppColors.validMove),
                ),
              if (rankLabel != null && BoardStyle.showCoordinates)
                Positioned(
                  left: size * 0.06,
                  top: size * 0.05,
                  child: Text(rankLabel!, style: labelStyle),
                ),
              if (fileLabel != null && BoardStyle.showCoordinates)
                Positioned(
                  right: size * 0.06,
                  bottom: size * 0.05,
                  child: Text(fileLabel!, style: labelStyle),
                ),
              if (piece != null)
                Padding(
                  padding: EdgeInsets.all(size * 0.06),
                  child: PieceImage(piece: piece!),
                ),
              // Modern style: a dot on empty squares, a ring around captures
              if (isValidMove && showHint && !BoardStyle.classicMoveHints)
                Center(
                  child: piece == null
                      ? Container(
                          width: size * 0.32,
                          height: size * 0.32,
                          decoration: const BoxDecoration(
                            color: AppColors.moveHint,
                            shape: BoxShape.circle,
                          ),
                        )
                      : Container(
                          width: size * 0.94,
                          height: size * 0.94,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.moveHint,
                              width: size * 0.08,
                            ),
                          ),
                        ),
                ),
            ],
          );
        },
      ),
    );
  }
}
