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
    Color? squareColor;

    //if selected, square is green
    if(isSelected){
      squareColor = Colors.green;
    }
    else if(isValidMove){
      squareColor = Colors.green[300];
    }

    //otherwise, its white or black
    else{
      squareColor = isWhite? foregroundcolor:backgroundcolor;
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        color:squareColor,
        margin: EdgeInsets.all(isValidMove? 8:0),
        child: piece != null
            ? Image.asset(
                piece!.imagePath,
                color: piece!.isWhite ? Colors.white : Colors.black,
              )
            : null,
      ),
    );
  }
}
