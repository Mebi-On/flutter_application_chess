import 'package:flutter/material.dart';
import 'package:flutter_application_chess/play_screen.dart';
///import 'package:flutter_application_chess/Pages/home.dart';
// ignore: duplicate_import
import 'play_screen.dart'; 



void main() {
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home:  PlayScreen(),// Board() to test chess game 
                         // HomeScreen() to test Home screen 
                         //PlayScreen()
    );
  }
}
