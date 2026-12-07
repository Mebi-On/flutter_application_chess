enum ChessPeiceType {king, queen, pawn, rook, knight, bishop} // Helps specify difere4nt types of things 


class ChessPeice {
  final ChessPeiceType type; // pawn or knight or etc
  final bool isWhite; // Position on the board 
  final String imagePath; // Image of piece being selected 

  ChessPeice({required this.type, required this.imagePath,  required this.isWhite});
}