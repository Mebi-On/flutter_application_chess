import 'dart:math';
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
      else if (selectedPeice != null &&
          board[row][col] != null &&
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
  List<List<int>> calculateRawValidMoves(int row, int col, ChessPeice? piece,
      {bool includeCastling = true}) {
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
        //moves in all directions but only 1 space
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
            continue; // skip this direction but keep checking the others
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

        // Castling (left out when we only want the squares a piece attacks)
        if (includeCastling) {
          candidateMoves.addAll(_castlingMoves(row, col, piece));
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

  //Castling moves for a king that hasn't moved yet
  List<List<int>> _castlingMoves(int row, int col, ChessPeice king) {
    List<List<int>> moves = [];
    final int homeRow = king.isWhite ? 7 : 0;
    final bool kingMoved = king.isWhite ? whiteKingMoved : blackKingMoved;
    final bool leftRookMoved =
        king.isWhite ? whiteRookLeftMoved : blackRookLeftMoved;
    final bool rightRookMoved =
        king.isWhite ? whiteRookRightMoved : blackRookRightMoved;

    // The king must be on its starting square, unmoved and not in check
    if (kingMoved ||
        row != homeRow ||
        col != 4 ||
        isKingInCheck(king.isWhite)) {
      return moves;
    }

    bool isOwnRook(ChessPeice? p) =>
        p != null && p.type == ChessPeiceType.rook && p.isWhite == king.isWhite;

    // Kingside (O-O): f and g empty, and the king doesn't pass through check on f
    if (!rightRookMoved &&
        isOwnRook(board[homeRow][7]) &&
        board[homeRow][5] == null &&
        board[homeRow][6] == null &&
        NextMoveSafe(king, row, col, homeRow, 5)) {
      moves.add([homeRow, 6]);
    }

    // Queenside (O-O-O): b, c and d empty, and the king doesn't pass through check on d
    if (!leftRookMoved &&
        isOwnRook(board[homeRow][0]) &&
        board[homeRow][1] == null &&
        board[homeRow][2] == null &&
        board[homeRow][3] == null &&
        NextMoveSafe(king, row, col, homeRow, 3)) {
      moves.add([homeRow, 2]);
    }

    // The landing square (g or c) is checked by calculateRealValidMoves
    return moves;
  }

  //Calculate Real valid moves
  // Keeps only the moves that don't leave your own king in check.
  // This now applies to the king as well, so it can't walk into check.
  List<List<int>> calculateRealValidMoves(
      int row, int col, ChessPeice? piece, bool checkSim) {
    List<List<int>> candidateMoves =
        calculateRawValidMoves(row, col, piece, includeCastling: checkSim);

    if (!checkSim || piece == null) {
      return candidateMoves;
    }

    return candidateMoves
        .where((move) => NextMoveSafe(piece, row, col, move[0], move[1]))
        .toList();
  }

  //Movement (called from inside setState in pieceSelected)
  void movePiece(int newRow, int newCol) {
    final ChessPeice piece = selectedPeice!;

    // If the player kills an enemy piece
    final ChessPeice? capturedPiece = board[newRow][newCol];
    if (capturedPiece != null) {
      //add piece to its designated list ie white pieces go to the whitePiece taken list
      if (capturedPiece.isWhite) {
        whitePieceTaken.add(capturedPiece);
      } else {
        blackPieceTaken.add(capturedPiece);
      }
    }

    // Once anything moves from or onto a rook's starting corner, that rook
    // can't castle any more (it either moved or was captured)
    _markCornerUsed(selectedRow, selectedCol);
    _markCornerUsed(newRow, newCol);

    if (piece.type == ChessPeiceType.king) {
      // Castling: the king moves two squares, so bring the rook across too
      if ((newCol - selectedCol).abs() == 2) {
        if (newCol == 6) {
          board[newRow][5] = board[newRow][7];
          board[newRow][7] = null;
        } else if (newCol == 2) {
          board[newRow][3] = board[newRow][0];
          board[newRow][0] = null;
        }
      }

      //Update king position and castling rights for this colour only
      if (piece.isWhite) {
        whiteKingMoved = true;
        whiteKingPos = [newRow, newCol];
      } else {
        blackKingMoved = true;
        blackKingPos = [newRow, newCol];
      }
    }

    //move the piece and clear the old position
    board[newRow][newCol] = piece;
    board[selectedRow][selectedCol] = null;

    // Pawn promotion: a pawn that reaches the last row becomes a queen
    if (piece.type == ChessPeiceType.pawn && (newRow == 0 || newRow == 7)) {
      board[newRow][newCol] = ChessPeice(
          type: ChessPeiceType.queen,
          imagePath: 'lib/images/black-queen.png',
          isWhite: piece.isWhite);
    }

    //Is the opponent's king now in check?
    kingcheck = isKingInCheck(!isWhiteTurn);

    //clear selected piece
    selectedPeice = null;
    selectedRow = -1;
    selectedCol = -1;
    validMoves = [];

    //Change turns
    isWhiteTurn = !isWhiteTurn;

    // Game over if the side to move has no legal moves:
    // checkmate if they're in check, stalemate (draw) if not
    if (!hasAnyLegalMove(isWhiteTurn)) {
      final String message = kingcheck
          ? "Checkmate! ${isWhiteTurn ? 'Black' : 'White'} wins"
          : "Stalemate - it's a draw";
      // Show the dialog after this frame, not in the middle of setState
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _showGameOver(message));
    }
  }

  void _markCornerUsed(int row, int col) {
    if (row == 7 && col == 0) whiteRookLeftMoved = true;
    if (row == 7 && col == 7) whiteRookRightMoved = true;
    if (row == 0 && col == 0) blackRookLeftMoved = true;
    if (row == 0 && col == 7) blackRookRightMoved = true;
  }

  //Is King in Check
  bool isKingInCheck(bool isWhiteKing) {
    //get the position of the king
    List<int> kingPosition = isWhiteKing ? whiteKingPos : blackKingPos;

    //check if any enemy piece attacks the king's square
    for (int i = 0; i < 8; i++) {
      for (int j = 0; j < 8; j++) {
        //skip empty squares and pieces of the same colour
        if (board[i][j] == null || board[i][j]!.isWhite == isWhiteKing) {
          continue;
        }

        // Only the squares this piece attacks matter, so castling is left out
        // (including it here made isKingInCheck call itself endlessly)
        List<List<int>> attackedSquares = calculateRawValidMoves(
            i, j, board[i][j],
            includeCastling: false);

        if (attackedSquares.any((move) =>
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

  //Does this side have at least one legal move?
  bool hasAnyLegalMove(bool isWhiteSide) {
    for (int i = 0; i < 8; i++) {
      for (int j = 0; j < 8; j++) {
        //skips empty spaces and the other colour's pieces
        if (board[i][j] == null || board[i][j]!.isWhite != isWhiteSide) {
          continue;
        }
        if (calculateRealValidMoves(i, j, board[i][j], true).isNotEmpty) {
          return true;
        }
      }
    }
    return false;
  }

  //CHECKMATE: the king is in check AND there are no legal moves
  bool isCheckMate(bool isWhiteKing) {
    return isKingInCheck(isWhiteKing) && !hasAnyLegalMove(isWhiteKing);
  }

  //Game over dialog (checkmate or stalemate)
  void _showGameOver(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: Text(message),
        actions: [
          //Replay Game
          TextButton(onPressed: resetGame, child: const Text("Play Again")),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext); // close the dialog
              Navigator.pop(context); // leave the board
            },
            child: const Text("Back Home"),
          ),
        ],
      ),
    );
  }

  //Reset Game
  void resetGame() {
    Navigator.pop(context); // close the dialog
    setState(() {
      _initializeBoard();
      isWhiteTurn = true;
      kingcheck = false;
      selectedPeice = null;
      selectedRow = -1;
      selectedCol = -1;
      validMoves = [];
      whitePieceTaken.clear();
      blackPieceTaken.clear();
      whiteKingPos = [7, 4];
      blackKingPos = [0, 4];
      whiteKingMoved = false;
      blackKingMoved = false;
      whiteRookLeftMoved = false;
      whiteRookRightMoved = false;
      blackRookLeftMoved = false;
      blackRookRightMoved = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        actions: [
          PopupMenuButton(
            onSelected: (value) {
              if (value == "Menu") {
                Navigator.push(context,
                    MaterialPageRoute(builder: (context) => const HomeScreen()));
              }
            },
            itemBuilder: (BuildContext context) => [
              const PopupMenuItem(value: 'Menu', child: Text('Menu'))
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // The board is always a square that fits the screen: as wide as
            // possible, but never taller than the space left over after the
            // status line and the two captured-piece areas (each boardSize / 6).
            const double padding = 8;
            const double statusHeight = 32;
            final double availableWidth = constraints.maxWidth - padding * 2;
            final double availableHeight =
                constraints.maxHeight - padding * 2 - statusHeight;
            final double boardSize =
                max(0.0, min(availableWidth, availableHeight / (1 + 2 / 6)));

            return Center(
              child: Padding(
                padding: const EdgeInsets.all(padding),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    //White pieces taken
                    _buildCapturedPieces(whitePieceTaken, true, boardSize),

                    //Game status
                    SizedBox(
                      height: statusHeight,
                      child: Center(
                        child: Text(
                          "${isWhiteTurn ? 'White' : 'Black'} to move"
                          "${kingcheck ? '  -  CHECK!' : ''}",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight:
                                kingcheck ? FontWeight.bold : FontWeight.normal,
                            color: kingcheck ? Colors.red : null,
                          ),
                        ),
                      ),
                    ),

                    //Chess board
                    SizedBox(
                      width: boardSize,
                      height: boardSize,
                      child: GridView.builder(
                          padding: EdgeInsets.zero,
                          itemCount: 8 * 8,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 8),
                          itemBuilder: (context, index) {
                            //get the row and col position of this square
                            int row = index ~/ 8;
                            int col = index % 8;

                            //check if the square is selected
                            bool isSelected =
                                selectedRow == row && selectedCol == col;

                            // check if this square is a valid move
                            bool isValidMove = validMoves.any((position) =>
                                position[0] == row && position[1] == col);

                            return Square(
                              isWhite: isWhite(index),
                              piece: board[row][col],
                              isSelected: isSelected,
                              isValidMove: isValidMove,
                              onTap: () => pieceSelected(row, col),
                            );
                          }),
                    ),

                    //Black pieces taken
                    _buildCapturedPieces(blackPieceTaken, false, boardSize),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // Captured pieces: up to 12 per row, sized relative to the board,
  // with room for two rows (a side can lose at most 15 pieces)
  Widget _buildCapturedPieces(
      List<ChessPeice> pieces, bool isWhite, double boardSize) {
    final double pieceSize = boardSize / 12;
    return SizedBox(
      width: boardSize,
      height: pieceSize * 2,
      child: Wrap(
        children: [
          for (final piece in pieces)
            SizedBox(
              width: pieceSize,
              height: pieceSize,
              child: DeadPiece(imagePath: piece.imagePath, isWhite: isWhite),
            ),
        ],
      ),
    );
  }
}
