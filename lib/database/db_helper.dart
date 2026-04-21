import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DBHelper {
  static Database? _db;

  static Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDB();
    return _db!;
  }

  static Future<Database> _initDB() async {
    final path = join(await getDatabasesPath(), 'productos.db');

    return await openDatabase(
      path,
      version: 5,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  // ================= CREACIÓN =================
  static Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE productos(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre TEXT,
        precio REAL,
        categoria TEXT,
        stock INTEGER,
        unidad TEXT,
        imagen TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE ventas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        total REAL,
        fecha TEXT
      )
    ''');

    // 🔥 SNAPSHOT CORRECTO
    await db.execute('''
      CREATE TABLE detalle_venta (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        venta_id INTEGER,
        producto_id INTEGER,
        nombre TEXT,
        precio REAL,
        cantidad INTEGER,
        unidad TEXT,
        subtotal REAL
      )
    ''');
  }

  // ================= MIGRACIONES =================
  static Future<void> _onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await db.execute("ALTER TABLE productos ADD COLUMN categoria TEXT");
      await db.execute("ALTER TABLE productos ADD COLUMN stock INTEGER");
      await db.execute("ALTER TABLE productos ADD COLUMN unidad TEXT");
    }

    if (oldVersion < 3) {
      await db.execute("ALTER TABLE productos ADD COLUMN imagen TEXT");
    }

    if (oldVersion < 4) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS ventas (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          total REAL,
          fecha TEXT
        )
      ''');
    }

    // 🔥 FIX REAL DEL ERROR "no such column: nombre"
    if (oldVersion < 5) {
      await db.execute("DROP TABLE IF EXISTS detalle_venta");

      await db.execute('''
        CREATE TABLE detalle_venta (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          venta_id INTEGER,
          producto_id INTEGER,
          nombre TEXT,
          precio REAL,
          cantidad INTEGER,
          unidad TEXT,
          subtotal REAL
        )
      ''');
    }
  }

  // ================= PRODUCTOS =================

  static Future<void> insertProduct(
    String nombre,
    double precio,
    String categoria,
    int stock,
    String unidad,
    String? imagen,
  ) async {
    final db = await database;

    await db.insert('productos', {
      'nombre': nombre,
      'precio': precio,
      'categoria': categoria,
      'stock': stock,
      'unidad': unidad,
      'imagen': imagen,
    });
  }

  static Future<List<Map<String, dynamic>>> getProducts() async {
    final db = await database;
    return await db.query('productos');
  }

  // ================= VENTAS =================

  static Future<void> registrarVenta(
    List<Map<String, dynamic>> carrito,
    double total,
  ) async {
    final db = await database;

    await db.transaction((txn) async {
      final ventaId = await txn.insert('ventas', {
        'total': total,
        'fecha': DateTime.now().toIso8601String(),
      });

      for (var item in carrito) {
        final cantidad = int.tryParse(item['cantidad'].toString()) ?? 0;
        final precio = double.tryParse(item['precio'].toString()) ?? 0.0;

        final nombre = item['nombre'];
        final unidad = item['unidad'];
        final subtotal = precio * cantidad;

        // 🔥 SNAPSHOT COMPLETO
        await txn.insert('detalle_venta', {
          'venta_id': ventaId,
          'producto_id': item['id'],
          'nombre': nombre,
          'precio': precio,
          'cantidad': cantidad,
          'unidad': unidad,
          'subtotal': subtotal,
        });

        // 🔻 DESCONTAR STOCK
        await txn.rawUpdate(
          '''
          UPDATE productos
          SET stock = CASE 
            WHEN stock - ? < 0 THEN 0 
            ELSE stock - ? 
          END
          WHERE id = ?
        ''',
          [cantidad, cantidad, item['id']],
        );
      }
    });
  }

  // ================= REPORTES =================

  static Future<List<Map<String, dynamic>>> getVentasPorDia() async {
    final db = await database;

    return await db.rawQuery('''
      SELECT 
        DATE(fecha) as fecha,
        SUM(total) as total
      FROM ventas
      GROUP BY DATE(fecha)
      ORDER BY fecha DESC
    ''');
  }

  static Future<List<Map<String, dynamic>>> getDetallePorFecha(
    String fecha,
  ) async {
    final db = await database;

    // 🔥 YA NO DEPENDE DE productos
    return await db.rawQuery(
      '''
      SELECT 
        nombre,
        precio,
        cantidad,
        unidad,
        subtotal
      FROM detalle_venta
      INNER JOIN ventas v ON v.id = detalle_venta.venta_id
      WHERE DATE(v.fecha) = ?
    ''',
      [fecha],
    );
  }

  static Future<List<Map<String, dynamic>>> getDetallePorMes(String mes) async {
    final db = await database;

    return await db.rawQuery(
      '''
    SELECT 
      p.nombre,
      p.unidad,
      dv.cantidad,
      dv.precio,
      v.fecha
    FROM detalle_venta dv
    INNER JOIN ventas v ON v.id = dv.venta_id
    INNER JOIN productos p ON p.id = dv.producto_id
    WHERE strftime('%Y-%m', v.fecha) = ?
  ''',
      [mes],
    );
  }
}
