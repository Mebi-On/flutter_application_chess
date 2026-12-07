import 'package:flutter/material.dart';
import 'package:flutter_application_chess/Components/dead_piece.dart';
import 'package:flutter_application_chess/Components/piece.dart';
import 'package:flutter_application_chess/Components/square.dart';
import 'package:flutter_application_chess/helper/helper.dart';
import 'package:flutter_application_chess/home.dart';


class Board extends StatefulWidget {
  const Board({super.key});

  @override
  State<Board> createState() => _BoardState();
}

class _BoardState extends State<Board> {
  // A 2D list representing the chessboard
  // with each position possibly has a chess peice
  late List<List<ChessPeice?>> board;

  //The currrently selected peice
  // null if none aree selected
  ChessPeice? selectedPeice;

  //row index of selected piece
  //Inital val of -1, no peiece is surrently selected
  int selectedRow = -1;

  //col index of selected piece
  //Inital val of -1, no peiece is surrently selected
  int selectedCol = -1;

  //valid moves for sselected piece
  // each move is represented as a list with 2 elements: row & col
  List<List<int>> validMoves = [];

  //List of white captured pieces
  List<ChessPeice> whitePieceTaken = [];

  //List of black capture pieces
  List<ChessPeice> blackPieceTaken = [];

  //Player Turns bool
  bool isWhiteTurn = true;

  //Tracking thee king, currenrt and future positions
  List<int> whiteKingPos = [7, 4];
  List<int> blackKingPos = [0, 4];
  bool kingcheck = false;

  //Castling Logic
  bool blackKingMoved = false;
  bool whiteKingMoved = false;
  bool blackRookLeftMoved = false;
  bool blackRookRightMoved = false;
  bool whiteRookLeftMoved = false;
  bool whiteRookRightMoved = false;

  //STOCKFISH initializartion
  // late Stockfish stockfish;

  @override
  void initState() {
    // stockfish = Stockfish();
    super.initState();
    _initializeBoard();
  }

  // @override
  // void dispose() {
  //   stockfish.dispose();
  //   super.dispose();
  // }

  //Initialize board
  void _initializeBoard() {
    //Initialize the board with nulls, no piecies in any position
    List<List<ChessPeice?>> newBoard =
        List.generate(8, (indx) => List.generate(8, (index) => null));

    //Pawn Positon
    for (int i = 0; i < 8; i++) {
      newBoard[1][i] = ChessPeice(
          type: ChessPeiceType.pawn,
          imagePath: 'lib/images/black-pawn.png',
          isWhite: false);
      // placed in first row, itterated through i
      newBoard[6][i] = ChessPeice(
          type: ChessPeiceType.pawn,
          imagePath: 'lib/images/black-pawn.png',
          isWhite: true);
    }

    //Knight Position
    newBoard[0][1] = ChessPeice(
        type: ChessPeiceType.knight,
        imagePath: 'lib/images/black-knight.png',
        isWhite: false);
    newBoard[0][6] = ChessPeice(
        type: ChessPeiceType.knight,
        imagePath: 'lib/images/black-knight.png',
        isWhite: false);
    newBoard[7][1] = ChessPeice(
        type: ChessPeiceType.knight,
        imagePath: 'lib/images/black-knight.png',
        isWhite: true);
    newBoard[7][6] = ChessPeice(
        type: ChessPeiceType.knight,
        imagePath: 'lib/images/black-knight.png',
        isWhite: true);

    //Rook
    newBoard[0][0] = ChessPeice(
        type: ChessPeiceType.rook,
        imagePath: 'lib/images/black-rook.png',
        isWhite: false);
    newBoard[0][7] = ChessPeice(
        type: ChessPeiceType.rook,
        imagePath: 'lib/images/black-rook.png',
        isWhite: false);
    newBoard[7][0] = ChessPeice(
        type: ChessPeiceType.rook,
        imagePath: 'lib/images/black-rook.png',
        isWhite: true);
    newBoard[7][7] = ChessPeice(
        type: ChessPeiceType.rook,
        imagePath: 'lib/images/black-rook.png',
        isWhite: true);

    //Bishop
    newBoard[0][2] = ChessPeice(
        type: ChessPeiceType.bishop,
        imagePath: 'lib/images/black-bishop.png',
        isWhite: false);
    newBoard[0][5] = ChessPeice(
        type: ChessPeiceType.bishop,
        imagePath: 'lib/images/black-bishop.png',
        isWhite: false);
    newBoard[7][2] = ChessPeice(
        type: ChessPeiceType.bishop,
        imagePath: 'lib/images/black-bishop.png',
        isWhite: true);
    newBoard[7][5] = ChessPeice(
        type: ChessPeiceType.bishop,
        imagePath: 'lib/images/black-bishop.png',
        isWhite: true);

    //King
    newBoard[0][4] = ChessPeice(
        type: ChessPeiceType.king,
        imagePath: 'lib/images/black-king.png',
        isWhite: false);
    newBoard[7][4] = ChessPeice(
        type: ChessPeiceType.king,
        imagePath: 'lib/images/black-king.png',
        isWhite: true);

    //Queen
    newBoard[0][3] = ChessPeice(
        type: ChessPeiceType.queen,
        imagePath: 'lib/images/black-queen.png',
        isWhite: false);
    newBoard[7][3] = ChessPeice(
        type: ChessPeiceType.queen,
        imagePath: 'lib/images/black-queen.png',
        isWhite: true);

    board = newBoard;
  }

  //USER PEICE SELECT
  void pieceSelected(int row, int col) {
    // Include int row &col or it would not be able to retrive its vals
    setState(() {
      //Inital selection, No piece has been selected yet
      if (selectedPeice == null && board[row][col] != null) {
        if (board[row][col]!.isWhite == isWhiteTurn) {
          selectedPeice = board[row][col];
          selectedCol = col;
          selectedRow = row;
        }
      }

      //Allow the user to select another piece when another has already been selected
      else if (board[row][col] != null &&
          board[row][col]!.isWhite == selectedPeice!.isWhite) {
        selectedPeice = board[row][col];
        selectedCol = col;
        selectedRow = row;
      }

      //move selected piece
      //if there is a piece selected and uset taps a square that is a valid move
      else if (selectedPeice != null &&
          validMoves.any((element) => element[0] == row && element[1] == col)) {
        movePiece(row, col);
      }

      //if the piece is selected, calculate it's valid moves
      validMoves = calculateRealValidMoves(
          selectedRow, selectedCol, selectedPeice, true);

    });
  }

  //Calculate Raw valid moves
  List<List<int>> calculateRawValidMoves(int row, int col, ChessPeice? piece) {
    List<List<int>> candidateMoves = [];

    if (piece == null) {
      return [];
    }

    //directions based on color
    int direction = piece.isWhite ? -1 : 1;

    switch (piece.type) {
      case ChessPeiceType.pawn:
        // Move 1 space up, Square no occupied
        if (isInBoard(row + direction, col) &&
            board[row + direction][col] == null) {
          candidateMoves.add([row + direction, col]);
        }

        // Move 2 spaces up on first turn
        // Black piec at row 1 or || white piece at row 6
        if ((row == 1 && !piece.isWhite) || (row == 6 && piece.isWhite)) {
          if (isInBoard(row + 2 * direction, col) &&
              board[row + 2 * direction][col] == null &&
              board[row + direction][col] == null) {
            candidateMoves.add([row + 2 * direction, col]);
          }
        }

        // Kills diagonally
        if (isInBoard(row + direction, col - 1) &&
            board[row + direction][col - 1] != null &&
            board[row + direction][col - 1]!.isWhite != piece.isWhite) {
          candidateMoves.add([row + direction, col - 1]);
        }
        if (isInBoard(row + direction, col + 1) &&
            board[row + direction][col + 1] != null &&
            board[row + direction][col + 1]!.isWhite != piece.isWhite) {
          candidateMoves.add([row + direction, col + 1]);
        }

        break;
      case ChessPeiceType.rook:
        //moves horizontally and vertcally to the max direction
        var directions = [
          [-1, 0], //up
          [1, 0], //down
          [0, 1], //right
          [0, -1] //left
        ];
        //while loop to find max
        for (var direction in directions) {
          var i = 1;
          while (true) {
            var newRow = row + i * direction[0];
            var newCol = col + i * direction[1];
            if (!isInBoard(newRow, newCol)) {
              break;
            }
            //kill condition
            if (board[newRow][newCol] != null) {
              if (board[newRow][newCol]!.isWhite != piece.isWhite) {
                candidateMoves.add([newRow, newCol]);
              }
              break;
            }
            candidateMoves.add([newRow, newCol]);
            i++;
          }
        }
        break;
      case ChessPeiceType.bishop:
        //moves diagonally
        var directions = [
          [-1, -1], //upleft
          [-1, 1],
          [1, -1],
          [1, 1] // down right
        ];
        for (var direction in directions) {
          var i = 1;
          while (true) {
            var newRow = row + i * direction[0];
            var newCol = col + i * direction[1];
            if (!isInBoard(newRow, newCol)) {
              break;
            }
            //kill condition
            if (board[newRow][newCol] != null) {
              if (board[newRow][newCol]!.isWhite != piece.isWhite) {
                candidateMoves.add([newRow, newCol]);
              }
              break;
            }
            candidateMoves.add([newRow, newCol]);
            i++;
          }
        }
        break;
      case ChessPeiceType.knight:
        //L shape moves
        var knightMoves = [
          [-2, -1], //up 2 left 1
          [-2, 1], //up 2 right 1
          [2, -1], //dowm 2 left 1
          [2, 1], //down 2 right 1
          [-1, -2], //up 1 left 2
          [-1, 2], //up 1 right 2
          [1, -2], //down 1 left 2
          [1, 2] //down 1 right 2
        ];
        // valid moves
        for (var move in knightMoves) {
          var newRow = row + move[0];
          var newCol = col + move[1];
          if (!isInBoard(newRow, newCol)) {
            continue;
          }
          //kill condition
          if (board[newRow][newCol] != null) {
            if (board[newRow][newCol]!.isWhite != piece.isWhite) {
              candidateMoves.add([newRow, newCol]);
            }
            continue;
          }
          candidateMoves.add([newRow, newCol]);
        }
        break;
      case ChessPeiceType.king:
        //moves in all cairections but only 1 space
        var directions = [
          [-1, 0], //up
          [1, 0], //down
          [0, 1], //right
          [0, -1], //left
          [-1, -1], //upleft
          [-1, 1],
          [1, -1],
          [1, 1] // down right
        ];
        for (var direction in directions) {
          var newRow = row + direction[0];
          var newCol = col + direction[1];
          if (!isInBoard(newRow, newCol)) {
            break;
          }
          //kill condition
          if (board[newRow][newCol] != null) {
            if (board[newRow][newCol]!.isWhite != piece.isWhite) {
              candidateMoves.add([newRow, newCol]);
            }
            break;
          }
          candidateMoves.add([newRow, newCol]);
        }
        // Castling: Add castling moves if the conditions are met
  if (!piece.isWhite && !blackKingMoved) {
    // Kingside castling (O-O)
    if (!blackRookRightMoved &&
        board[0][5] == null &&
        board[0][6] == null &&
        !isKingInCheck(false) &&
        !NextMoveSafe(piece, row, col, 0, 5) &&
        !NextMoveSafe(piece, row, col, 0, 6)) {
      candidateMoves.add([0, 6]); // King moves to g8
    }

    // Queenside castling (O-O-O)
    if (!blackRookLeftMoved &&
        board[0][1] == null &&
        board[0][2] == null &&
        board[0][3] == null &&
        !isKingInCheck(false) &&
        !NextMoveSafe(piece, row, col, 0, 2) &&
        !NextMoveSafe(piece, row, col, 0, 3)) {
      candidateMoves.add([0, 2]); // King moves to c8
    }
  } else if (piece.isWhite && !whiteKingMoved) {
    // Kingside castling (O-O)
    if (!whiteRookRightMoved &&
        board[7][5] == null &&
        board[7][6] == null &&
        !isKingInCheck(true) &&
        !NextMoveSafe(piece, row, col, 7, 5) &&
        !NextMoveSafe(piece, row, col, 7, 6)) {
      candidateMoves.add([7, 6]); // King moves to g1
    }

    // Queenside castling (O-O-O)
    if (!whiteRookLeftMoved &&
        board[7][1] == null &&
        board[7][2] == null &&
        board[7][3] == null &&
        !isKingInCheck(true) &&
        !NextMoveSafe(piece, row, col, 7, 2) &&
        !NextMoveSafe(piece, row, col, 7, 3)) {
      candidateMoves.add([7, 2]); // King moves to c1
    }
  }

        break;
      case ChessPeiceType.queen:
        //moves in all cairections
        var directions = [
          [-1, 0], //up
          [1, 0], //down
          [0, 1], //right
          [0, -1], //left
          [-1, -1], //upleft
          [-1, 1],
          [1, -1],
          [1, 1] // down right
        ];
        for (var direction in directions) {
          var i = 1;
          while (true) {
            var newRow = row + i * direction[0];
            var newCol = col + i * direction[1];
            if (!isInBoard(newRow, newCol)) {
              break;
            }
            //kill condition
            if (board[newRow][newCol] != null) {
              if (board[newRow][newCol]!.isWhite != piece.isWhite) {
                candidateMoves.add([newRow, newCol]);
              }
              break;
            }
            candidateMoves.add([newRow, newCol]);
            i++;
          }
        }
        break;
      default:
    }
    return candidateMoves;
  }

  //Calculate Real valid moves
  List<List<int>> calculateRealValidMoves(
      int row, int col, ChessPeice? piece, bool checkSim) {
    List<List<int>> realValidMoves = [];
    List<List<int>> candidateMoves = calculateRawValidMoves(row, col, piece);

    //Filter out ones that would cause Check
    if (checkSim && piece != null && piece.type != ChessPeiceType.king) {
       bool isKingWhite = piece.isWhite;
    
    // Check if the king of the current color is in check
    if (isKingInCheck(isKingWhite)) {
      for (var move in candidateMoves) {
        int endRow = move[0];
        int endCol = move[1];

        //Checks to see if the move will result in check
        if (NextMoveSafe(piece, row, col, endCol, endRow)) {
          realValidMoves.add(move);
        }
      }
    }else {
      // If the king is not in check, regular simulation applies
      for (var move in candidateMoves) {
        int endRow = move[0];
        int endCol = move[1];

        // Checks to see if the move will result in check (skip this for king)
        if (piece.type != ChessPeiceType.king) {
          if (NextMoveSafe(piece, row, col, endCol, endRow)) {
            realValidMoves.add(move);
          }
        } else {
          realValidMoves.add(move); // King moves are not filtered here
        }
      }
    }
    }else {
      realValidMoves = candidateMoves;
    }
    // Debug print to check the real valid moves
    print("Real valid moves for peice at ($row, $col): $realValidMoves");
    
    return realValidMoves;
  }

  //Movement
  void movePiece(int newRow, int newCol) {
     print("Moving ${selectedPeice?.type} from ($selectedRow, $selectedCol) to ($newRow, $newCol)");
    // If the player kills an enemy peice
    if (board[newRow][newCol] != null) {
      //add piece to its designated list ie white pieces go to the whitePiece taken list
      var capturedPiece = board[newRow][newCol];
      if (capturedPiece!.isWhite) {
        whitePieceTaken.add(capturedPiece);
      } else {
        blackPieceTaken.add(capturedPiece);
      }
    }
    // Castling move logic
  if (selectedPeice!.type == ChessPeiceType.king) {
    if (selectedPeice!.isWhite) {
      whiteKingMoved = true;
      if (newRow == 7 && newCol == 6) { // Kingside castling (O-O)
        board[7][5] = board[7][7]; // Move rook from h1 to f1
        board[7][7] = null;
        whiteRookRightMoved = true;
      } if (newRow == 7 && newCol == 2) { // Queenside castling (O-O-O)
        board[7][3] = board[7][0]; // Move rook from a1 to d1
        board[7][0] = null;
        whiteRookLeftMoved = true;
      }
    } 
      blackKingMoved = true;
      if (newRow == 0 && newCol == 6) { // Kingside castling (O-O)
        board[0][5] = board[0][7]; // Move rook from h8 to f8
        board[0][7] = null;
        blackRookRightMoved = true;
      } if (newRow == 0 && newCol == 2) { // Queenside castling (O-O-O)
        board[0][3] = board[0][0]; // Move rook from a8 to d8
        board[0][0] = null;
        blackRookLeftMoved = true;
    }
  }

  // If a rook or king is moved, update its "moved" status
  if (selectedPeice!.type == ChessPeiceType.rook) {
    if (selectedPeice!.isWhite) {
      if (selectedRow == 7 && selectedCol == 0) {
        whiteRookLeftMoved = true;
      } else if (selectedRow == 7 && selectedCol == 7) {
        whiteRookRightMoved = true;
      }
    } else {
      if (selectedRow == 0 && selectedCol == 0) {
        blackRookLeftMoved = true;
      } else if (selectedRow == 0 && selectedCol == 7) {
        blackRookRightMoved = true;
      }
    }
  }

    //Check if king is being moved
    if (selectedPeice!.type == ChessPeiceType.king) {
      //Updated king position
      if (selectedPeice!.isWhite) {
        whiteKingPos = [newRow, newCol];
      } else {
        blackKingPos = [newRow, newCol];
      }
    }

    //move the piece and clear the old position
    board[newRow][newCol] = selectedPeice;
    board[selectedRow][selectedCol] = null;

    //Check if king is in check
    if (isKingInCheck(!isWhiteTurn)) {
      kingcheck = true;
    } else {
      kingcheck = false;
    }

    //clear sleclected peiece
    setState(() {
      selectedPeice = null;
      selectedRow = -1;
      selectedCol = -1;
      validMoves = [];
    });

    //Check if its Checkmate
    if (isCheckMate(!isWhiteTurn)) {
      showDialog(
          context: context,
          builder: (context) => AlertDialog(
                title: const Text("Check Mate"),
                actions: [
                  //Replay Game
                  TextButton(
                      onPressed: resetGame, child: const Text("Play Again")),
                  const TextButton(onPressed: null, child: Text("Back Home"))
                ],
              ));
    }

    //Change turns
    isWhiteTurn = !isWhiteTurn;
  }

  //Is King in Check
  bool isKingInCheck(bool isWhiteKing) {
    //get the position of the king
    List<int> kingPosition = isWhiteKing ? whiteKingPos : blackKingPos;

    //checl if king can be attacked
    for (int i = 0; i < 8; i++) {
      for (int j = 0; j < 8; j++) {
        //skip squares with empty oer same color squares
        if (board[i][j] == null || board[i][j]!.isWhite == isWhiteKing) {
          continue;
        }

        List<List<int>> pieceValidMOoves =
            calculateRealValidMoves(i, j, board[i][j], false);

        //Check if Kingsd position is in this peices valid moves '
        if (pieceValidMOoves.any((move) =>
            move[0] == kingPosition[0] && move[1] == kingPosition[1])) {
          return true;
        }
      }
    }
    return false;
  }

  //Simulate a futue move to see if its safe
  // ignore: non_constant_identifier_names
  bool NextMoveSafe(
      ChessPeice piece, int startRow, int startCol, int endRow, int endCol) {
    //Save the current board state
    ChessPeice? originalDestiationPiece = board[endRow][endCol];

    //If its the king being selected, save the current positon and update to the new one
    List<int>? originalKingPos;
    if (piece.type == ChessPeiceType.king) {
      originalKingPos = piece.isWhite ? whiteKingPos : blackKingPos;

      //Update king's position
      if (piece.isWhite) {
        whiteKingPos = [endRow, endCol];
      } else {
        blackKingPos = [endRow, endCol];
      }
    }

    //Simulate the future move
    board[endRow][endCol] = piece;
    board[startRow][startCol] = null;

    //is the king in check?
    bool kingInCheck = isKingInCheck(piece.isWhite);

    //restore board to original state
    board[startRow][startCol] = piece;
    board[endRow][endCol] = originalDestiationPiece;

    //If the piece was the king, restore its original position
    if (piece.type == ChessPeiceType.king) {
      if (piece.isWhite) {
        whiteKingPos = originalKingPos!;
      } else {
        blackKingPos = originalKingPos!;
      }
    }

    //If king is in check = true, means its not a safe move
    return !kingInCheck;
  }

  //CHECKMATE??
  bool isCheckMate(bool isWhiteKing) {
    //If the king is in check, else not checkmate
    if (isKingInCheck(isWhiteKing)) {
      return false;
    }

    //If the player has any legal moves, if so then it is not checkmate
    for (int i = 0; i < 8; i++) {
      for (int j = 0; j < 8; j++) {
        //skips empty spaces and the other colors peices
        if (board[i][j] == null || board[i][j]!.isWhite != isWhiteKing) {
          continue;
        }

        List<List<int>> pieceValidMoves =
            calculateRealValidMoves(i, j, board[i][j], true);

        //if this piece has any valid moves, then not checkmate
        if (pieceValidMoves.isNotEmpty) {
          return false;
        }
      }
    }

    //Checkmate conditns !!!
    return true;
  }

  //Rest Game
  void resetGame() {
    Navigator.pop(context);
    isWhiteTurn = true;
    _initializeBoard();
    kingcheck = false;
    whitePieceTaken.clear();
    blackPieceTaken.clear();
    whiteKingPos = [7, 4];
    blackKingPos = [0, 4];
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
    appBar: AppBar(
      automaticallyImplyLeading: false,
        actions : [
          PopupMenuButton(
            onSelected: (value) {
              if (value == "Menu"){
                Navigator.push(
                  context, 
                  MaterialPageRoute(builder: (context) => const HomeScreen())
            );
          }
        }, 
        itemBuilder: (BuildContext context) => [
          const PopupMenuItem(
            value: 'Menu' ,
            child: Text('Menu')
           )
          ],
        ),
      ],),
    body: Column(
      children: [
        //White Pieces taken
        Expanded(
            child: GridView.builder(
          itemCount: whitePieceTaken.length,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 8),
          itemBuilder: (context, index) => DeadPiece(
            imagePath: whitePieceTaken[index].imagePath,
            isWhite: true,
          ),
        )),

        //GAMER STATUS
        Text(kingcheck ? "CHECK!!" : ""),

        //
        Text("Slected Piece: $selectedPeice"),

        //Chess board
        Expanded(
          flex: 3,
          child: GridView.builder(
              itemCount: 8 * 8, // Makes the a;lreadu greated grid 8x8
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount:
                      8), // Creates 8 digit row that repeats to infinit
              itemBuilder: (context, index) {
                //get the row and col position of thios square
                int row = index ~/ 8;
                int col = index % 8;

                //check if the square is selected
                bool isSelected = selectedRow == row && selectedCol == col;

                // check if this square is a valid move
                bool isValidMove = false;
                for (var position in validMoves) {
                  //compare rows & cols
                  if (position[0] == row && position[1] == col) {
                    isValidMove = true;
                  }
                }

                return Square(
                  isWhite: isWhite(index),
                  piece: board[row][col],
                  isSelected: isSelected,
                  isValidMove: isValidMove,
                  onTap: () => pieceSelected(row, col),
                );
              }),
        ),

        //Blavck Pieces taken
        Expanded(
            child: GridView.builder(
          itemCount: blackPieceTaken.length,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 8),
          itemBuilder: (context, index) => DeadPiece(
            imagePath: blackPieceTaken[index].imagePath,
            isWhite: true,
          ),
        )),
      ],
     )
    );
  }
}
