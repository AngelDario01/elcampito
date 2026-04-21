import 'package:el_campito/screens/report/report_screen.dart';
import 'package:flutter/material.dart';
import '../screens/products/products_screen.dart';
import '../screens/sale/sale_screen.dart';

class Sidebar extends StatelessWidget {
  const Sidebar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 250,
      color: const Color.fromARGB(199, 118, 186, 241),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),

          // 🔥 LOGO CORREGIDO
          ListTile(
            leading: Image.asset(
              "assets/imagen1.jpg",
              width: 40,
              height: 40,
              fit: BoxFit.contain,
            ),
            title: const Text(
              "El Campito",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),

          const Divider(),

          _item(Icons.point_of_sale, "Ventas", () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const SalesScreen()),
            );
          }),

          _item(Icons.inventory, "Productos", () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const ProductsScreen()),
            );
          }),

          _item(Icons.money, "Gastos", () {}),

          const Divider(),

          _item(Icons.bar_chart, "Informes", () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const ReportsScreen()),
            );
          }),
          _item(Icons.campaign, "Promociones", () {}),
          _item(Icons.people, "Clientes", () {}),
        ],
      ),
    );
  }

  Widget _item(IconData icon, String text, VoidCallback onTap) {
    return ListTile(leading: Icon(icon), title: Text(text), onTap: onTap);
  }
}
