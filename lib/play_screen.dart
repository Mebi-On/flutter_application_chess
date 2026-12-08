import 'dart:math';
import "package:flutter/material.dart";
import 'board.dart';

class PlayScreen extends StatefulWidget {
  const PlayScreen({super.key});

  @override
  State<PlayScreen> createState() => _PlayScreenState();
}

class _PlayScreenState extends State<PlayScreen> {
  @override
  Widget build(BuildContext context) {
    // Logo is 30% of the smaller screen side, between 60 and 180 pixels
    final Size screen = MediaQuery.sizeOf(context);
    final double logoRadius =
        (min(screen.width, screen.height) * 0.3).clamp(60.0, 180.0).toDouble();

    return Scaffold(
      body: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 40, 
              vertical: 30
          ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: logoRadius,
              backgroundColor: Colors.white,
              backgroundImage: AssetImage(
                  "lib/images/chess_piece_king_on_transparent_background__by_prussiaart_dcpnfcn-fullview.png"),
            ),
            const SizedBox(
              height: 20,
            ),
            ElevatedButton(
                onPressed: () {
                  Navigator.push(context,
                      MaterialPageRoute(builder: (context) => const Board()));
                },
                style: ElevatedButton.styleFrom(
                  
                ),
                child: const Text("Play"))
          ],
        ),
      ),
    ));
  }
}
