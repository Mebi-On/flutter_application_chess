import "package:flutter/material.dart";


class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.grey,
        title: const Text(
          "Flutter Chess",
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        children:  [
          buildGameType('Player vs Computer', Icons.computer, (){
            print ('Player vs Computer');
          }
          ),
          buildGameType('Player vs Player', Icons.person, (){
            print ('Player vs Computer');
          }
          ),
          buildGameType('Settings', Icons.settings, (){
            print ('Player vs Computer');
          }
          ),
          buildGameType('label', Icons.star_border, (){
            print ('Player vs Computer');
          }
          ),
        ],
      ),
    );
  }
}

Widget buildGameType(String lable, IconData? icon, Function() onTap){
  return InkWell(
    onTap: onTap,
    child: Card(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon (icon),
                  const SizedBox(height: 15),
                  Text(lable, style: const TextStyle(fontWeight: FontWeight.bold))
                ],
              ),
            ),
  );
}
