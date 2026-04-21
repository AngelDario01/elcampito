import 'package:flutter/material.dart';

class TopBar extends StatelessWidget {
  const TopBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      color: const Color.fromARGB(199, 118, 186, 241),
      child: Row(
        children: [
          const SizedBox(width: 10),

          const Text(
            "BIENVENIDO",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),

          const Spacer(),

          const Icon(Icons.notifications),
          const SizedBox(width: 10),
          const CircleAvatar(child: Icon(Icons.person)),
        ],
      ),
    );
  }
}
