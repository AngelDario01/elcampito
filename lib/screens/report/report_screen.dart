import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import '../../database/db_helper.dart';
import '../../widgets/sidebar.dart';
import '../../widgets/topbar.dart';

import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  List<Map<String, dynamic>> ventas = [];

  @override
  void initState() {
    super.initState();
    _loadVentas();
  }

  Future<void> _loadVentas() async {
    final data = await DBHelper.getVentasPorDia();
    if (!mounted) return;

    setState(() {
      ventas = data;
    });
  }

  String f(dynamic n) => (n as num).toDouble().toStringAsFixed(2);

  // ================= AGRUPAR PRODUCTOS =================
  List<Map<String, dynamic>> _agruparDetalle(List detalle) {
    final Map<String, Map<String, dynamic>> map = {};

    for (var d in detalle) {
      final key = "${d['nombre']}_${d['precio']}_${d['unidad']}";

      final precio = double.tryParse(d['precio'].toString()) ?? 0.0;
      final cantidad = int.tryParse(d['cantidad'].toString()) ?? 0;

      if (!map.containsKey(key)) {
        map[key] = {
          'nombre': d['nombre'],
          'precio': precio,
          'unidad': d['unidad'] ?? 'pz',
          'cantidad': cantidad,
          'subtotal': precio * cantidad,
        };
      } else {
        map[key]!['cantidad'] += cantidad;
        map[key]!['subtotal'] += precio * cantidad;
      }
    }

    return map.values.toList();
  }

  // ================= EXPORTAR PDF =================
  Future<void> _exportarPDF(String fecha, List detalle) async {
    final pdf = pw.Document();

    final logoBytes = await rootBundle.load('assets/imagen1.jpg');
    final logo = pw.MemoryImage(logoBytes.buffer.asUint8List());

    final agrupado = _agruparDetalle(detalle);

    double total = agrupado.fold(
      0.0,
      (sum, d) => sum + (d['subtotal'] as double),
    );

    pdf.addPage(
      pw.Page(
        margin: const pw.EdgeInsets.all(24),
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Image(logo, width: 80),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      "REPORTE DE VENTAS",
                      style: pw.TextStyle(
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text("Fecha: $fecha"),
                  ],
                ),
              ],
            ),

            pw.SizedBox(height: 20),

            pw.Table.fromTextArray(
              headers: ["Producto", "Precio", "Cantidad", "Subtotal"],
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              data: agrupado.map((d) {
                return [
                  "${d['nombre']}",
                  "\$${f(d['precio'])}",
                  "${d['cantidad']} ${d['unidad']}",
                  "\$${f(d['subtotal'])}",
                ];
              }).toList(),
            ),

            pw.SizedBox(height: 20),

            pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Text(
                "TOTAL: \$${f(total)}",
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.green,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    // ================= GUARDADO SEGURO (FIX WINDOWS) =================

    String? outputPath = await FilePicker.platform.getDirectoryPath();
    if (outputPath == null) return;

    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final file = File('$outputPath/reporte_${fecha}_$timestamp.pdf');

    // evitar archivo bloqueado
    if (await file.exists()) {
      await file.delete();
    }

    final bytes = await pdf.save();
    await file.writeAsBytes(bytes, flush: true);

    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text("PDF guardado en:\n${file.path}")));
  }

  // ================= DETALLE =================
  void _verDetalle(String fecha) async {
    final rawDetalle = await DBHelper.getDetallePorFecha(fecha);
    final detalle = _agruparDetalle(rawDetalle);

    if (!mounted) return;

    double total = detalle.fold(
      0.0,
      (sum, d) => sum + (d['subtotal'] as double),
    );

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text("Detalle de ventas - $fecha"),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800, maxHeight: 500),
          child: detalle.isEmpty
              ? const Center(child: Text("No hay productos"))
              : Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      color: const Color(0xFFEFEFEF),
                      child: const Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: Text(
                              "Producto",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              "Precio",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              "Cantidad",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              "Subtotal",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),

                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          children: detalle.map((d) {
                            return Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: const BoxDecoration(
                                border: Border(
                                  bottom: BorderSide(color: Colors.black12),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    flex: 3,
                                    child: Text("${d['nombre']}"),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Text("\$${f(d['precio'])}"),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Text(
                                      "${d['cantidad']} (${d['unidad']})",
                                    ),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Text("\$${f(d['subtotal'])}"),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        "TOTAL: \$${f(total)}",
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cerrar"),
          ),
          ElevatedButton.icon(
            onPressed: () => _exportarPDF(fecha, rawDetalle),
            icon: const Icon(Icons.picture_as_pdf),
            label: const Text("Exportar PDF"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          const Sidebar(),

          Expanded(
            child: Column(
              children: [
                const TopBar(),

                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      "Informes de Ventas",
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                Expanded(
                  child: ventas.isEmpty
                      ? const Center(child: Text("No hay ventas"))
                      : ListView.builder(
                          itemCount: ventas.length,
                          itemBuilder: (_, i) {
                            final v = ventas[i];

                            return Card(
                              child: ListTile(
                                leading: const Icon(Icons.calendar_today),
                                title: Text("Fecha: ${v['fecha']}"),
                                trailing: Text(
                                  "\$${f(v['total'])}",
                                  style: const TextStyle(
                                    color: Colors.green,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                onTap: () => _verDetalle(v['fecha']),
                              ),
                            );
                          },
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
