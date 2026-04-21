import 'dart:io';
import 'package:flutter/material.dart';
import '../../database/db_helper.dart';
import '../../widgets/sidebar.dart';
import '../../widgets/topbar.dart';
import 'add_product_dialog.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  List<Map<String, dynamic>> productos = [];
  List<Map<String, dynamic>> filtrados = [];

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

  void _openDialog() async {
    final result = await showDialog(
      context: context,
      builder: (_) => const AddProductDialog(),
    );

    if (result == true && mounted) {
      await _loadProducts();
    }
  }

  void _deleteProduct(int id) async {
    final confirm = await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Eliminar"),
        content: const Text("¿Seguro que deseas eliminar este producto?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancelar"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Eliminar"),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final db = await DBHelper.database;
      await db.delete('productos', where: 'id = ?', whereArgs: [id]);

      if (!mounted) return;
      await _loadProducts();
    }
  }

  void _editProduct(Map<String, dynamic> producto) async {
    final result = await showDialog(
      context: context,
      builder: (_) => AddProductDialog(producto: producto),
    );

    if (result == true && mounted) {
      await _loadProducts();
    }
  }

  String formatearPrecio(dynamic precio) {
    return (precio as num).toDouble().toStringAsFixed(2);
  }

  void _verImagen(String path, int id) {
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black.withOpacity(0.2),
        pageBuilder: (_, __, ___) {
          return GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Material(
              type: MaterialType.transparency,
              child: Stack(
                children: [
                  Center(
                    child: Hero(
                      tag: 'img_$id',
                      child: InteractiveViewer(
                        minScale: 0.5,
                        maxScale: 4,
                        child: Image.file(File(path)),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 30,
                    right: 20,
                    child: IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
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

                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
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
                      const SizedBox(width: 10),
                      ElevatedButton.icon(
                        onPressed: _openDialog,
                        icon: const Icon(Icons.add),
                        label: const Text("Agregar producto"),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: filtrados.isEmpty
                      ? const Center(child: Text("No hay productos"))
                      : Padding(
                          padding: const EdgeInsets.all(16),
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              double width = constraints.maxWidth;

                              int crossAxisCount = (width / 350).floor();
                              if (crossAxisCount < 1) crossAxisCount = 1;

                              return GridView.builder(
                                itemCount: filtrados.length,
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: crossAxisCount,
                                      crossAxisSpacing: 16,
                                      mainAxisSpacing: 16,
                                      childAspectRatio: 2.8,
                                    ),
                                itemBuilder: (context, index) {
                                  final p = filtrados[index];

                                  int stock = p['stock'] ?? 0;
                                  bool sinStock = stock <= 0;

                                  return Stack(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          boxShadow: const [
                                            BoxShadow(
                                              color: Colors.black12,
                                              blurRadius: 6,
                                            ),
                                          ],
                                        ),
                                        child: Row(
                                          children: [
                                            GestureDetector(
                                              onTap: () {
                                                if (p['imagen'] != null) {
                                                  _verImagen(
                                                    p['imagen'],
                                                    p['id'],
                                                  );
                                                }
                                              },
                                              child: Container(
                                                width: 55,
                                                height: 55,
                                                decoration: BoxDecoration(
                                                  color: const Color(
                                                    0xFFF5F5F5,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                                child: ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                  child: p['imagen'] != null
                                                      ? Hero(
                                                          tag: 'img_${p['id']}',
                                                          child: Image.file(
                                                            File(p['imagen']),
                                                            fit: BoxFit.cover,
                                                          ),
                                                        )
                                                      : const Icon(Icons.image),
                                                ),
                                              ),
                                            ),

                                            const SizedBox(width: 10),

                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  Text(
                                                    p['nombre'],
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),

                                                  Text(
                                                    p['categoria'] ??
                                                        'Sin categoría',
                                                    style: const TextStyle(
                                                      fontSize: 10,
                                                      color: Colors.black54,
                                                    ),
                                                  ),

                                                  Text(
                                                    "Unidad: ${p['unidad'] ?? '-'}",
                                                    style: const TextStyle(
                                                      fontSize: 10,
                                                      color: Colors.black45,
                                                    ),
                                                  ),

                                                  // 🔥 STOCK INTELIGENTE
                                                  Text(
                                                    sinStock
                                                        ? "Sin productos"
                                                        : "Stock: $stock ${p['unidad']}",
                                                    style: TextStyle(
                                                      fontSize: 10,
                                                      color: sinStock
                                                          ? Colors.red
                                                          : Colors.green,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),

                                            Text(
                                              "\$${formatearPrecio(p['precio'])}",
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),

                                      Positioned(
                                        top: 4,
                                        right: 4,
                                        child: PopupMenuButton<String>(
                                          icon: const Icon(
                                            Icons.more_vert,
                                            size: 18,
                                          ),
                                          onSelected: (value) {
                                            if (value == 'edit') {
                                              _editProduct(p);
                                            } else if (value == 'delete') {
                                              _deleteProduct(p['id']);
                                            }
                                          },
                                          itemBuilder: (context) => const [
                                            PopupMenuItem(
                                              value: 'edit',
                                              child: Text("Editar"),
                                            ),
                                            PopupMenuItem(
                                              value: 'delete',
                                              child: Text("Eliminar"),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              );
                            },
                          ),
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
