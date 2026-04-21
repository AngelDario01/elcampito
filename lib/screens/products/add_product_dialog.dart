import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../../database/db_helper.dart';

class AddProductDialog extends StatefulWidget {
  final Map<String, dynamic>? producto;

  const AddProductDialog({super.key, this.producto});

  @override
  State<AddProductDialog> createState() => _AddProductDialogState();
}

class _AddProductDialogState extends State<AddProductDialog> {
  final _nombreController = TextEditingController();
  final _precioController = TextEditingController();
  final _stockController = TextEditingController();

  String? categoria;
  String? unidad;
  File? imagen;

  final picker = ImagePicker();

  @override
  void initState() {
    super.initState();

    if (widget.producto != null) {
      final p = widget.producto!;

      _nombreController.text = p['nombre'];
      _precioController.text = (p['precio'] as num).toDouble().toStringAsFixed(
        2,
      ); // 👈 FIX
      _stockController.text = p['stock'].toString();
      categoria = p['categoria'];
      unidad = p['unidad'];

      if (p['imagen'] != null && p['imagen'].toString().isNotEmpty) {
        imagen = File(p['imagen']);
      }
    }
  }

  Future<void> _pickImage() async {
    final picked = await picker.pickImage(source: ImageSource.gallery);

    if (picked != null) {
      final dir = await getApplicationDocumentsDirectory();
      final path = "${dir.path}/${DateTime.now().millisecondsSinceEpoch}.jpg";
      final newImage = await File(picked.path).copy(path);

      setState(() {
        imagen = newImage;
      });
    }
  }

  bool _validarCampos() {
    if (_nombreController.text.trim().isEmpty ||
        _precioController.text.trim().isEmpty ||
        _stockController.text.trim().isEmpty ||
        categoria == null ||
        unidad == null) {
      _mostrarError("Todos los campos son obligatorios");
      return false;
    }

    if (double.tryParse(_precioController.text) == null) {
      _mostrarError("Precio inválido");
      return false;
    }

    if (int.tryParse(_stockController.text) == null) {
      _mostrarError("Stock inválido");
      return false;
    }

    return true;
  }

  void _mostrarError(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.producto != null;

    return AlertDialog(
      title: Text(isEdit ? "Editar Producto" : "Nuevo Producto"),
      content: SingleChildScrollView(
        child: Column(
          children: [
            GestureDetector(
              onTap: _pickImage,
              child: imagen == null
                  ? Container(
                      height: 100,
                      width: 100,
                      color: Colors.grey[300],
                      child: const Icon(Icons.camera_alt),
                    )
                  : Image.file(imagen!, height: 100),
            ),

            TextField(
              controller: _nombreController,
              decoration: const InputDecoration(labelText: "Nombre"),
            ),

            // 💰 PRECIO
            TextField(
              controller: _precioController,
              decoration: const InputDecoration(labelText: "Precio"),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(
                  RegExp(r'^\d*\.?\d{0,2}'),
                ), // ✅ FIX
              ],
              onChanged: (value) {
                if (value.isEmpty) return;

                double? val = double.tryParse(value);

                if (val != null) {
                  final newText = val.toStringAsFixed(2);

                  if (newText != value) {
                    _precioController.value = TextEditingValue(
                      text: newText,
                      selection: TextSelection.collapsed(
                        offset: newText.length,
                      ),
                    );
                  }
                }
              },
            ),

            // 🔢 STOCK
            TextField(
              controller: _stockController,
              decoration: const InputDecoration(labelText: "Stock"),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            ),

            DropdownButtonFormField<String>(
              value: categoria,
              hint: const Text("Categoría"),
              items: [
                "Quimicos de Lavado",
                "Cercos Electricos",
                "Lácteos",
                "Accesorios para Ganado",
                "Refacciones para Ordeño",
              ].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (value) => setState(() => categoria = value),
            ),

            DropdownButtonFormField<String>(
              value: unidad,
              hint: const Text("Unidad"),
              items: [
                "Pieza",
                "Metros",
                "Juego",
                "Rollo",
              ].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (value) => setState(() => unidad = value),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Cancelar"),
        ),
        ElevatedButton(
          onPressed: () async {
            if (!_validarCampos()) return;

            final db = await DBHelper.database;

            // 👇 GARANTIZA .00 AL GUARDAR
            final precioFormateado = double.parse(
              _precioController.text,
            ).toStringAsFixed(2);

            final imagenPath = imagen != null ? imagen!.path : null;

            if (isEdit) {
              await db.update(
                'productos',
                {
                  'nombre': _nombreController.text,
                  'precio': double.parse(precioFormateado),
                  'categoria': categoria!,
                  'stock': int.parse(_stockController.text),
                  'unidad': unidad!,
                  'imagen': imagenPath,
                },
                where: 'id = ?',
                whereArgs: [widget.producto!['id']],
              );
            } else {
              await DBHelper.insertProduct(
                _nombreController.text,
                double.parse(precioFormateado),
                categoria!,
                int.parse(_stockController.text),
                unidad!,
                imagenPath,
              );
            }

            Navigator.pop(context, true);
          },
          child: Text(isEdit ? "Actualizar" : "Guardar"),
        ),
      ],
    );
  }
}
