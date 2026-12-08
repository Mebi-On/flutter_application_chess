import 'package:flutter/material.dart';
import 'package:flutter_application_chess/Components/piece.dart';
import 'package:flutter_application_chess/values/colors.dart';

class Square extends StatelessWidget {
  final bool isWhite;
  final ChessPeice? piece;
  final bool isSelected;
  final bool isValidMove;
  final void Function()? onTap;

  const Square({
    super.key, 
    required this.isWhite, 
    required this.piece,
    required this.isSelected,
    required this.onTap,
    required this.isValidMove
    });

  @override
  Widget build(BuildContext context) {
    // Normal checkered colour, or bright green when selected
    final Color? squareColor =
        isSelected ? Colors.green : (isWhite ? foregroundcolor : backgroundcolor);

    return GestureDetector(
      onTap: onTap,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Everything inside the square scales with the square's size,
          // so it looks the same on a phone, a tablet or a desktop window
          final double size = constraints.maxWidth;

          return Container(
            color: squareColor,
            child: Container(
              // Valid moves get a lighter green inset
              margin: EdgeInsets.all(isValidMove ? size * 0.08 : 0),
              color: isValidMove ? Colors.green[300] : null,
              padding: EdgeInsets.all(size * 0.06),
              child: piece != null
                  ? Image.asset(
                      piece!.imagePath,
                      fit: BoxFit.contain,
                      color: piece!.isWhite ? Colors.white : Colors.black,
                    )
                  : null,
            ),
          );
        },
      ),
    );
  }
}
