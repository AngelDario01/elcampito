import 'package:flutter/material.dart';
import '../../widgets/sidebar.dart';
import '../../widgets/topbar.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          // 🔹 Sidebar
          const Sidebar(),

          // 🔹 Contenido principal
          Expanded(
            child: Column(
              children: [
                const TopBar(),

                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: GridView.count(
                      crossAxisCount: 4,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      children: const [],
                    ),
                  ),
                ),
                Text("© 2024 El Campito POS - Todos los derechos reservados"),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
