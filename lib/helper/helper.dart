bool isWhite(int index) {
  int row = index ~/ 8; //Int dvision, gives the row
  int col = index % 8; // Remainder, gives the column

  //alternates the squares' colors
  bool isWhite = (row + col) % 2 == 0;

  return isWhite; // To create checkered pattern
}

bool isInBoard(int row, int col){
  return row >= 0 && row < 8 && col >= 0 && col < 8;
}