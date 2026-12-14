import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart'; // 👈 NUEVO IMPORT

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('kancha_v3.db'); 
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getApplicationDocumentsDirectory();
    final path = join(dbPath.path, filePath);
    return await openDatabase(path, version: 1, onCreate: _createDB, onConfigure: (db) async {
      await db.execute('PRAGMA foreign_keys = ON');
    });
  }

  // 👈 NUEVO: Base de datos en memoria para las pruebas
  Future<Database> get testDatabase async {
    if (_database != null) return _database!;
    _database = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: _createDB,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
      ),
    );
    return _database!;
  }

  // 👈 NUEVO: Limpiar la base de datos entre pruebas
  Future<void> resetForTesting() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }

  String hashPassword(String password, {String salt = 'kancha_salt_2026'}) {
    final bytes = utf8.encode(password + salt);
    return sha256.convert(bytes).toString();
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''CREATE TABLE sedes (id_sede INTEGER PRIMARY KEY AUTOINCREMENT, nombre TEXT NOT NULL, direccion TEXT NOT NULL, ciudad TEXT NOT NULL, telefono TEXT, hora_apertura TEXT NOT NULL, hora_cierre TEXT NOT NULL, dias_atencion TEXT NOT NULL DEFAULT 'Lunes a Domingo', cuenta_cobro TEXT, imagen_url TEXT, estado TEXT NOT NULL DEFAULT 'Activa', fecha_registro TEXT NOT NULL)''');
    
    await db.execute('''CREATE TABLE usuarios (id_usuario INTEGER PRIMARY KEY AUTOINCREMENT, nombre TEXT NOT NULL, apellido TEXT NOT NULL, email TEXT NOT NULL UNIQUE, contrasena_hash TEXT NOT NULL, telefono TEXT, descripcion_perfil TEXT, foto_perfil_url TEXT, tipo_usuario TEXT NOT NULL, id_sede INTEGER, estado TEXT NOT NULL DEFAULT 'Activo', fecha_registro TEXT NOT NULL, FOREIGN KEY (id_sede) REFERENCES sedes(id_sede))''');
    await db.execute('CREATE UNIQUE INDEX ux_usuarios_sede ON usuarios(id_sede) WHERE id_sede IS NOT NULL');
    
    await db.execute('CREATE TABLE deportes (id_deporte INTEGER PRIMARY KEY AUTOINCREMENT, nombre_deporte TEXT NOT NULL UNIQUE)');
    
    await db.execute('''CREATE TABLE canchas (id_cancha INTEGER PRIMARY KEY AUTOINCREMENT, id_sede INTEGER NOT NULL, nombre TEXT NOT NULL, tipo_superficie TEXT NOT NULL, capacidad INTEGER, precio_hora REAL NOT NULL, techada INTEGER NOT NULL DEFAULT 0, estado TEXT NOT NULL DEFAULT 'Disponible', FOREIGN KEY (id_sede) REFERENCES sedes(id_sede))''');
    
    await db.execute('''CREATE TABLE cancha_deporte (id_cancha INTEGER NOT NULL, id_deporte INTEGER NOT NULL, PRIMARY KEY (id_cancha, id_deporte), FOREIGN KEY (id_cancha) REFERENCES canchas(id_cancha), FOREIGN KEY (id_deporte) REFERENCES deportes(id_deporte))''');
    
    await db.execute('''CREATE TABLE reservas (id_reserva INTEGER PRIMARY KEY AUTOINCREMENT, id_usuario INTEGER NOT NULL, id_cancha INTEGER NOT NULL, fecha_reserva TEXT NOT NULL, hora_inicio TEXT NOT NULL, hora_fin TEXT NOT NULL, estado TEXT NOT NULL DEFAULT 'Pendiente', canal TEXT NOT NULL DEFAULT 'Online', fecha_creacion TEXT NOT NULL, FOREIGN KEY (id_usuario) REFERENCES usuarios(id_usuario), FOREIGN KEY (id_cancha) REFERENCES canchas(id_cancha))''');
    await db.execute('CREATE UNIQUE INDEX ux_reservas_horario ON reservas(id_cancha, fecha_reserva, hora_inicio) WHERE estado <> \'Cancelada\'');
    
    await db.execute('CREATE TABLE metodos_pago (id_metodo INTEGER PRIMARY KEY AUTOINCREMENT, nombre_metodo TEXT NOT NULL UNIQUE)');
    
    await db.execute('''CREATE TABLE pagos (id_pago INTEGER PRIMARY KEY AUTOINCREMENT, id_reserva INTEGER NOT NULL, id_metodo INTEGER NOT NULL, monto REAL NOT NULL, fecha_pago TEXT NOT NULL, estado_pago TEXT NOT NULL DEFAULT 'Pendiente', FOREIGN KEY (id_reserva) REFERENCES reservas(id_reserva), FOREIGN KEY (id_metodo) REFERENCES metodos_pago(id_metodo))''');
    
    await db.execute('''CREATE TABLE resenas (id_resena INTEGER PRIMARY KEY AUTOINCREMENT, id_reserva INTEGER NOT NULL UNIQUE, calificacion INTEGER NOT NULL, comentario TEXT, fecha TEXT NOT NULL, FOREIGN KEY (id_reserva) REFERENCES reservas(id_reserva))''');
    
    await db.execute('''CREATE TABLE mantenimientos (id_mantenimiento INTEGER PRIMARY KEY AUTOINCREMENT, id_cancha INTEGER NOT NULL, descripcion TEXT NOT NULL, fecha_inicio TEXT NOT NULL, fecha_fin TEXT, costo REAL, FOREIGN KEY (id_cancha) REFERENCES canchas(id_cancha))''');

    await db.rawInsert("INSERT INTO deportes (nombre_deporte) VALUES ('Fútbol'), ('Vóley'), ('Básquet'), ('Tenis'), ('Pádel')");
    await db.rawInsert("INSERT INTO metodos_pago (nombre_metodo) VALUES ('Efectivo'), ('Tarjeta'), ('Yape')");
    
    await db.rawInsert("INSERT INTO sedes (nombre, direccion, ciudad, telefono, hora_apertura, hora_cierre, estado, fecha_registro) VALUES ('La Comuna', 'Av. Alameda 120', 'Quillabamba', '987654321', '08:00', '22:00', 'Activa', datetime('now'))");
    await db.rawInsert("INSERT INTO canchas (id_sede, nombre, tipo_superficie, precio_hora, techada, estado) VALUES (1, 'Cancha Principal', 'Sintética', 50.0, 1, 'Disponible')");
    await db.rawInsert("INSERT INTO cancha_deporte (id_cancha, id_deporte) VALUES (1, 1)");
  }

  Future<Map<String, dynamic>?> login(String email, String password) async {
    final db = await instance.database;
    final hash = hashPassword(password);
    final res = await db.query('usuarios', where: 'email = ? AND contrasena_hash = ? AND estado = ?', whereArgs: [email, hash, 'Activo']);
    return res.isNotEmpty ? res.first : null;
  }

  Future<int> registerUser(String nombre, String apellido, String email, String password, String tipo, {int? idSede}) async {
    final db = await instance.database;
    return await db.insert('usuarios', {'nombre': nombre, 'apellido': apellido, 'email': email, 'contrasena_hash': hashPassword(password), 'tipo_usuario': tipo, 'id_sede': idSede, 'estado': 'Activo', 'fecha_registro': DateTime.now().toIso8601String()});
  }

  Future<int> updateProfile(int idUsuario, String nombre, String descripcion, String avatar) async {
    final db = await instance.database;
    return await db.update('usuarios', {'nombre': nombre, 'descripcion_perfil': descripcion, 'foto_perfil_url': avatar}, where: 'id_usuario = ?', whereArgs: [idUsuario]);
  }

  Future<int> crearSede(String nombre, String ciudad) async {
    final db = await instance.database;
    return await db.insert('sedes', {'nombre': nombre, 'direccion': 'Por definir', 'ciudad': ciudad, 'hora_apertura': '08:00', 'hora_cierre': '22:00', 'dias_atencion': 'Lunes a Domingo', 'estado': 'Activa', 'fecha_registro': DateTime.now().toIso8601String()});
  }

  Future<Map<String, dynamic>?> obtenerSede(int idSede) async {
    final db = await instance.database;
    final res = await db.query('sedes', where: 'id_sede = ?', whereArgs: [idSede]);
    return res.isNotEmpty ? res.first : null;
  }

  Future<int> actualizarSede(int idSede, String nombre, String direccion, String ciudad, String telefono, String apertura, String cierre, String dias, String? imagenUrl) async {
    final db = await instance.database;
    final data = {
      'nombre': nombre,
      'direccion': direccion, 
      'ciudad': ciudad,
      'telefono': telefono, 
      'hora_apertura': apertura, 
      'hora_cierre': cierre, 
      'dias_atencion': dias
    };
    if (imagenUrl != null) data['imagen_url'] = imagenUrl;
    return await db.update('sedes', data, where: 'id_sede = ?', whereArgs: [idSede]);
  }

  Future<List<Map<String, dynamic>>> obtenerDeportes() async {
    final db = await instance.database;
    return await db.query('deportes');
  }

  Future<List<int>> obtenerDeportesDeCancha(int idCancha) async {
    final db = await instance.database;
    final res = await db.query('cancha_deporte', columns: ['id_deporte'], where: 'id_cancha = ?', whereArgs: [idCancha]);
    return res.map((e) => e['id_deporte'] as int).toList();
  }

  Future<bool> checkOverlap(int idCancha, String fecha, String horaInicio, String horaFin) async {
    final db = await instance.database;
    final res = await db.rawQuery('SELECT COUNT(*) as count FROM reservas WHERE id_cancha = ? AND fecha_reserva = ? AND estado <> \'Cancelada\' AND ? < hora_fin AND ? > hora_inicio', [idCancha, fecha, horaInicio, horaFin]);
    return (res.first['count'] as int) > 0;
  }

  Future<List<Map<String, dynamic>>> obtenerHorasOcupadas(int idCancha, String fecha) async {
    final db = await instance.database;
    return await db.query('reservas', columns: ['hora_inicio', 'hora_fin'], where: "id_cancha = ? AND fecha_reserva = ? AND estado != 'Cancelada'", whereArgs: [idCancha, fecha]);
  }

  Future<int> crearReservaConPago({required int idUsuario, required int idCancha, required String fecha, required String horaInicio, required String horaFin, required double monto, required int idMetodo}) async {
    final db = await instance.database;
    return await db.transaction((txn) async {
      final res = await txn.rawQuery(
        'SELECT COUNT(*) as count FROM reservas WHERE id_cancha = ? AND fecha_reserva = ? AND estado <> \'Cancelada\' AND ? < hora_fin AND ? > hora_inicio', 
        [idCancha, fecha, horaInicio, horaFin]
      );
      if ((res.first['count'] as int) > 0) {
        throw Exception('HORARIO_OCUPADO');
      }

      final idReserva = await txn.insert('reservas', {'id_usuario': idUsuario, 'id_cancha': idCancha, 'fecha_reserva': fecha, 'hora_inicio': horaInicio, 'hora_fin': horaFin, 'estado': 'Confirmada', 'canal': 'Online', 'fecha_creacion': DateTime.now().toIso8601String()});
      await txn.insert('pagos', {'id_reserva': idReserva, 'id_metodo': idMetodo, 'monto': monto, 'fecha_pago': DateTime.now().toIso8601String(), 'estado_pago': idMetodo == 1 ? 'Pendiente' : 'Completado'});
      return idReserva;
    });
  }

  Future<List<Map<String, dynamic>>> obtenerReservasCliente(int idUsuario) async {
    final db = await instance.database;
    return await db.rawQuery('SELECT r.id_reserva, r.fecha_reserva, r.hora_inicio, r.hora_fin, r.estado, c.id_cancha, c.id_sede, c.precio_hora, c.tipo_superficie, c.nombre as nombre_cancha, s.nombre as nombre_sede, s.ciudad, s.direccion, s.imagen_url, p.monto as total, m.nombre_metodo as metodo_pago, (SELECT COUNT(*) FROM resenas rs WHERE rs.id_reserva = r.id_reserva) as tiene_resena FROM reservas r JOIN canchas c ON c.id_cancha = r.id_cancha JOIN sedes s ON s.id_sede = c.id_sede LEFT JOIN pagos p ON p.id_reserva = r.id_reserva LEFT JOIN metodos_pago m ON m.id_metodo = p.id_metodo WHERE r.id_usuario = ? ORDER BY r.fecha_reserva DESC', [idUsuario]);
  }

  Future<List<Map<String, dynamic>>> obtenerReservasSede(int idSede) async {
    final db = await instance.database;
    return await db.rawQuery('SELECT r.id_reserva, r.fecha_reserva, r.hora_inicio, r.hora_fin, r.estado, u.nombre || \' \' || u.apellido as cliente_nombre, u.telefono as cliente_tel, c.id_cancha, c.nombre as nombre_cancha, c.tipo_superficie, p.monto as total, m.nombre_metodo FROM reservas r JOIN canchas c ON c.id_cancha = r.id_cancha JOIN usuarios u ON u.id_usuario = r.id_usuario LEFT JOIN pagos p ON p.id_reserva = r.id_reserva LEFT JOIN metodos_pago m ON m.id_metodo = p.id_metodo WHERE c.id_sede = ? ORDER BY r.fecha_reserva DESC', [idSede]);
  }

  Future<int> cancelarReserva(int idReserva) async {
    final db = await instance.database;
    return await db.update('reservas', {'estado': 'Cancelada'}, where: 'id_reserva = ?', whereArgs: [idReserva]);
  }

  Future<int> eliminarReserva(int idReserva) async {
    final db = await instance.database;
    return await db.delete('reservas', where: 'id_reserva = ?', whereArgs: [idReserva]);
  }

  Future<int> crearResena(int idReserva, int calificacion, String comentario) async {
    final db = await instance.database;
    return await db.insert('resenas', {'id_reserva': idReserva, 'calificacion': calificacion, 'comentario': comentario, 'fecha': DateTime.now().toIso8601String()});
  }

  Future<int> crearCancha(int idSede, String nombre, String superficie, int capacidad, double precio, int techada, List<int> deportes) async {
    final db = await instance.database;
    return await db.transaction((txn) async {
      final idCancha = await txn.insert('canchas', {'id_sede': idSede, 'nombre': nombre, 'tipo_superficie': superficie, 'capacidad': capacidad, 'precio_hora': precio, 'techada': techada, 'estado': 'Disponible'});
      for (int idDep in deportes) {
        await txn.insert('cancha_deporte', {'id_cancha': idCancha, 'id_deporte': idDep});
      }
      return idCancha;
    });
  }

  Future<int> actualizarCancha(int idCancha, String nombre, int capacidad, double precio, String estado, List<int> deportes) async {
    final db = await instance.database;
    return await db.transaction((txn) async {
      await txn.update('canchas', {'nombre': nombre, 'capacidad': capacidad, 'precio_hora': precio, 'estado': estado}, where: 'id_cancha = ?', whereArgs: [idCancha]);
      await txn.delete('cancha_deporte', where: 'id_cancha = ?', whereArgs: [idCancha]);
      for (int idDep in deportes) {
        await txn.insert('cancha_deporte', {'id_cancha': idCancha, 'id_deporte': idDep});
      }
      return 1;
    });
  }

  Future<int> desactivarCancha(int idCancha) async {
    final db = await instance.database;
    return await db.update('canchas', {'estado': 'Inactiva'}, where: 'id_cancha = ?', whereArgs: [idCancha]);
  }

  Future<int> eliminarCancha(int idCancha) async {
    final db = await instance.database;
    return await db.transaction((txn) async {
      final reservas = await txn.query('reservas', columns: ['id_reserva'], where: 'id_cancha = ?', whereArgs: [idCancha]);
      for (var r in reservas) {
        final idReserva = r['id_reserva'];
        await txn.delete('pagos', where: 'id_reserva = ?', whereArgs: [idReserva]);
        await txn.delete('resenas', where: 'id_reserva = ?', whereArgs: [idReserva]);
      }
      await txn.delete('reservas', where: 'id_cancha = ?', whereArgs: [idCancha]);
      await txn.delete('mantenimientos', where: 'id_cancha = ?', whereArgs: [idCancha]);
      await txn.delete('cancha_deporte', where: 'id_cancha = ?', whereArgs: [idCancha]);
      return await txn.delete('canchas', where: 'id_cancha = ?', whereArgs: [idCancha]);
    });
  }

  Future<List<Map<String, dynamic>>> obtenerCanchasSede(int idSede) async {
    final db = await instance.database;
    return await db.query('canchas', where: 'id_sede = ?', whereArgs: [idSede]);
  }

  Future<List<Map<String, dynamic>>> obtenerSedesYCanchasParaHome() async {
    final db = await instance.database;
    
    final sedes = await db.query('sedes', where: "estado = 'Activa'");
    List<Map<String, dynamic>> resultado = [];

    for (var sede in sedes) {
      final idSede = sede['id_sede'];
      final canchas = await db.query('canchas', where: "id_sede = ? AND estado = 'Disponible'", whereArgs: [idSede]);
      List<Map<String, dynamic>> canchasConDatos = [];

      for (var cancha in canchas) {
        final idCancha = cancha['id_cancha'];
        
        final deportesRes = await db.rawQuery('''
          SELECT d.nombre_deporte FROM cancha_deporte cd
          JOIN deportes d ON d.id_deporte = cd.id_deporte
          WHERE cd.id_cancha = ?
        ''', [idCancha]);
        final deportes = deportesRes.map((e) => e['nombre_deporte'].toString()).toList();

        final reservasRes = await db.query('reservas', where: "id_cancha = ? AND estado = 'Confirmada'", whereArgs: [idCancha]);
        final reservas = reservasRes.map((e) => {
          'fecha': e['fecha_reserva'],
          'inicio': e['hora_inicio'],
          'fin': e['hora_fin'],
        }).toList();

        final canchaCompleta = Map<String, dynamic>.from(cancha);
        canchaCompleta['deportes'] = deportes;
        canchaCompleta['reservas'] = reservas;
        canchasConDatos.add(canchaCompleta);
      }

      final sedeCompleta = Map<String, dynamic>.from(sede);
      sedeCompleta['canchas'] = canchasConDatos;
      resultado.add(sedeCompleta);
    }
    return resultado;
  }
}