import 'dart:io';
import 'package:flutter/material.dart';
import '../../database/db_helper.dart';
import '../../widgets/sidebar.dart';
import '../../widgets/topbar.dart';

class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key});

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  List<Map<String, dynamic>> productos = [];
  List<Map<String, dynamic>> filtrados = [];
  List<Map<String, dynamic>> carrito = [];

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadProducts();
    _searchController.addListener(_filterProducts);
  }

  Future<void> _loadProducts() async {
    final data = await DBHelper.getProducts();
    if (!mounted) return;

    setState(() {
      productos = data;
      filtrados = data;
    });
  }

  void _filterProducts() {
    final query = _searchController.text.toLowerCase();

    setState(() {
      filtrados = productos.where((p) {
        return p['nombre'].toLowerCase().contains(query);
      }).toList();
    });
  }

  void _addToCart(Map<String, dynamic> producto) {
    final stock = int.tryParse(producto['stock'].toString()) ?? 0;

    final index = carrito.indexWhere((p) => p['id'] == producto['id']);

    if (index != -1) {
      final cantidadActual = carrito[index]['cantidad'];

      if (cantidadActual >= stock) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("No hay más stock disponible")),
        );
        return;
      }

      setState(() {
        carrito[index]['cantidad']++;
      });
    } else {
      if (stock <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("No hay mas productos disponibles")),
        );
        return;
      }

      setState(() {
        carrito.add({
          ...producto,
          'cantidad': 1,
          'precio': double.tryParse(producto['precio'].toString()) ?? 0.0,
        });
      });
    }
  }

  void _removeFromCart(int index) {
    setState(() {
      carrito.removeAt(index);
    });
  }

  void _changeQty(int index, int delta) {
    final item = carrito[index];
    final stock = int.tryParse(item['stock'].toString()) ?? 0;
    final nuevaCantidad = item['cantidad'] + delta;

    if (nuevaCantidad > stock) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Máxima cantidad alcanzada")),
      );
      return;
    }

    setState(() {
      item['cantidad'] = nuevaCantidad;

      if (item['cantidad'] <= 0) {
        carrito.removeAt(index);
      }
    });
  }

  double get total {
    return carrito.fold(0.0, (sum, item) {
      final precio = double.tryParse(item['precio'].toString()) ?? 0.0;
      final cantidad = int.tryParse(item['cantidad'].toString()) ?? 0;
      return sum + (precio * cantidad);
    });
  }

  String f(dynamic n) => (n as num).toDouble().toStringAsFixed(2);

  // 🔥 COBRAR CORREGIDO
  void _cobrar() {
    if (carrito.isEmpty) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        double pagoTemp = 0;

        return StatefulBuilder(
          builder: (context, setStateDialog) {
            double cambio = pagoTemp - total;

            return AlertDialog(
              title: const Text("Pago"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("Total: \$${f(total)}"),

                  TextField(
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: "Efectivo"),
                    onChanged: (v) {
                      setStateDialog(() {
                        pagoTemp = double.tryParse(v) ?? 0;
                      });
                    },
                  ),

                  const SizedBox(height: 10),

                  pagoTemp > 0
                      ? Column(
                          children: [
                            const Text(
                              "CAMBIO",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              "\$${f(cambio < 0 ? 0 : cambio)}",
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: cambio < 0 ? Colors.red : Colors.green,
                              ),
                            ),
                          ],
                        )
                      : const SizedBox(),
                ],
              ),

              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: const Text("Cancelar"),
                ),

                ElevatedButton(
                  onPressed: () async {
                    await DBHelper.registrarVenta(carrito, total);

                    if (!mounted) return;

                    setState(() {
                      carrito.clear();
                    });

                    Navigator.pop(context);

                    await _loadProducts();

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Venta realizada")),
                    );
                  },
                  child: const Text("Confirmar"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      body: Row(
        children: [
          const Sidebar(),

          Expanded(
            child: Column(
              children: [
                const TopBar(),

                Expanded(
                  child: Row(
                    children: [
                      // PRODUCTOS
                      Expanded(
                        flex: 3,
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: TextField(
                                controller: _searchController,
                                decoration: InputDecoration(
                                  hintText: "Buscar producto...",
                                  prefixIcon: const Icon(Icons.search),
                                  filled: true,
                                  fillColor: Colors.white,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
                              ),
                            ),

                            Expanded(
                              child: filtrados.isEmpty
                                  ? const Center(
                                      child: Text("No hay productos"),
                                    )
                                  : Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: GridView.builder(
                                        itemCount: filtrados.length,
                                        gridDelegate:
                                            const SliverGridDelegateWithFixedCrossAxisCount(
                                              crossAxisCount: 2,
                                              crossAxisSpacing: 16,
                                              mainAxisSpacing: 16,
                                              childAspectRatio: 2.8,
                                            ),
                                        itemBuilder: (context, index) {
                                          final p = filtrados[index];

                                          return GestureDetector(
                                            onTap: () => _addToCart(p),
                                            child: Container(
                                              padding: const EdgeInsets.all(12),
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                boxShadow: const [
                                                  BoxShadow(
                                                    color: Colors.black12,
                                                    blurRadius: 6,
                                                  ),
                                                ],
                                              ),
                                              child: Row(
                                                children: [
                                                  Container(
                                                    width: 55,
                                                    height: 55,
                                                    decoration: BoxDecoration(
                                                      color: const Color(
                                                        0xFFF5F5F5,
                                                      ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            10,
                                                          ),
                                                    ),
                                                    child: ClipRRect(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            10,
                                                          ),
                                                      child: p['imagen'] != null
                                                          ? Image.file(
                                                              File(p['imagen']),
                                                              fit: BoxFit.cover,
                                                            )
                                                          : const Icon(
                                                              Icons.image,
                                                            ),
                                                    ),
                                                  ),

                                                  const SizedBox(width: 10),

                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .center,
                                                      children: [
                                                        Text(
                                                          p['nombre'],
                                                          style:
                                                              const TextStyle(
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                              ),
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                        ),
                                                        Text(
                                                          p['categoria'] ??
                                                              'Sin categoría',
                                                          style:
                                                              const TextStyle(
                                                                fontSize: 10,
                                                                color: Colors
                                                                    .black54,
                                                              ),
                                                        ),
                                                        Text(
                                                          "Unidad: ${p['unidad'] ?? 'pza'}",
                                                          style:
                                                              const TextStyle(
                                                                fontSize: 10,
                                                                color: Colors
                                                                    .black45,
                                                              ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),

                                                  Text(
                                                    "\$${f(p['precio'])}",
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                            ),
                          ],
                        ),
                      ),

                      // CARRITO
                      Expanded(
                        flex: 2,
                        child: Container(
                          color: Colors.white,
                          child: Column(
                            children: [
                              Expanded(
                                child: carrito.isEmpty
                                    ? const Center(child: Text("Carrito vacío"))
                                    : ListView.builder(
                                        itemCount: carrito.length,
                                        itemBuilder: (_, i) {
                                          final item = carrito[i];

                                          return Container(
                                            margin: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 6,
                                            ),
                                            padding: const EdgeInsets.all(10),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              boxShadow: const [
                                                BoxShadow(
                                                  color: Colors.black12,
                                                  blurRadius: 5,
                                                ),
                                              ],
                                            ),
                                            child: Row(
                                              children: [
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        item['nombre'],
                                                        style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                      ),
                                                      Text(
                                                        "${item['cantidad']} ${item['unidad'] ?? 'pza'}",
                                                        style: const TextStyle(
                                                          fontSize: 12,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),

                                                Row(
                                                  children: [
                                                    IconButton(
                                                      icon: const Icon(
                                                        Icons.remove,
                                                        size: 18,
                                                      ),
                                                      onPressed: () =>
                                                          _changeQty(i, -1),
                                                    ),
                                                    Text(
                                                      item['cantidad']
                                                          .toString(),
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                    IconButton(
                                                      icon: const Icon(
                                                        Icons.add,
                                                        size: 18,
                                                      ),
                                                      onPressed: () =>
                                                          _changeQty(i, 1),
                                                    ),
                                                    IconButton(
                                                      icon: const Icon(
                                                        Icons.delete,
                                                        size: 18,
                                                      ),
                                                      onPressed: () =>
                                                          _removeFromCart(i),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          );
                                        },
                                      ),
                              ),

                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: const BoxDecoration(
                                  color: Color.fromARGB(255, 182, 61, 61),
                                  borderRadius: BorderRadius.vertical(
                                    top: Radius.circular(20),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      "COBRAR",
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text("Total: \$${f(total)}"),
                                    const SizedBox(height: 10),
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        minimumSize: const Size(
                                          double.infinity,
                                          50,
                                        ),
                                        backgroundColor: Colors.green,
                                      ),
                                      onPressed: _cobrar,
                                      child: const Text("Cobrar"),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
