import 'package:flutter_test/flutter_test.dart';
import 'package:kancha0/data/database_helper.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late DatabaseHelper dbHelper;

  setUpAll(() {
    // Inicializa SQLite para probar en la PC
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    dbHelper = DatabaseHelper.instance;
    // Limpiamos e inicializamos la base de datos en memoria antes de cada prueba
    await dbHelper.resetForTesting();
    await dbHelper.testDatabase; 
  });

  tearDown(() async {
    // Cerramos la base de datos al terminar cada prueba
    await dbHelper.resetForTesting();
  });

  test('Registro y Login funcionan correctamente', () async {
    // 1. PREPARAR
    final email = 'test@kancha.com';
    final pass = '123456';

    // 2. ACTUAR
    await dbHelper.registerUser('Juan', 'Perez', email, pass, 'Cliente');
    final usuarioLogueado = await dbHelper.login(email, pass);

    // 3. VERIFICAR
    expect(usuarioLogueado, isNotNull);
    expect(usuarioLogueado!['email'], email);
    expect(usuarioLogueado['nombre'], 'Juan');
  });

  test('No permite reservas con horarios cruzados', () async {
    // 1. PREPARAR
    await dbHelper.registerUser('Ana', 'Gomez', 'ana@test.com', '123', 'Cliente');
    final user = await dbHelper.login('ana@test.com', '123');
    final idUser = user!['id_usuario'];

    final fecha = '2026-05-20';

    // Primera reserva exitosa (18:00 a 20:00)
    await dbHelper.crearReservaConPago(
      idUsuario: idUser, idCancha: 1, fecha: fecha, 
      horaInicio: '18:00', horaFin: '20:00', monto: 100.0, idMetodo: 1
    );

    // 2. ACTUAR Y VERIFICAR (Intentar reservar 19:00 a 21:00 - Solapado)
    expect(
      () async => await dbHelper.crearReservaConPago(
        idUsuario: idUser, idCancha: 1, fecha: fecha, 
        horaInicio: '19:00', horaFin: '21:00', monto: 100.0, idMetodo: 1
      ),
      throwsA(predicate((e) => e.toString().contains('HORARIO_OCUPADO'))),
    );

    // Verificar que la segunda reserva NO se guardó (solo hay 1)
    final reservas = await dbHelper.obtenerHorasOcupadas(1, fecha);
    expect(reservas.length, 1); 
  });
}