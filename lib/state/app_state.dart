import 'package:flutter/material.dart';
import '../data/database_helper.dart';
import '../models/reservation.dart';
import '../models/review.dart';
import '../models/court.dart';
import '../models/field.dart';
import '../models/sports.dart';
import '../models/avatar_option.dart';

class AppState extends ChangeNotifier {
  final DatabaseHelper dbHelper = DatabaseHelper.instance;

  // Sesión
  int? idUsuario;
  String tipoUsuario = 'Cliente'; 
  int? idSede; 
  String nombre = 'Jugador';
  String statusPhrase = 'Listo para jugar ⚽';
  
  // Foto de perfil
  int avatarIndex = 0;
  String? fotoPerfilPath; 

  // Datos
  final List<Reservation> reservasCliente = [];
  List<Map<String, dynamic>> reservasSede = [];

  // Reseñas en memoria
  final Map<String, List<Review>> _reviews = {};
  List<Review> reviewsFor(String courtId) => List.unmodifiable(_reviews[courtId] ?? const []);
  int reviewsCountFor(String courtId) => _reviews[courtId]?.length ?? 0;
  
  double averageFor(String courtId, {double fallback = 0}) {
    final list = _reviews[courtId];
    if (list == null || list.isEmpty) return fallback;
    final sum = list.fold<double>(0, (a, r) => a + r.rating);
    return sum / list.length;
  }
  
  List<int> distributionFor(String courtId) {
    final list = _reviews[courtId] ?? const <Review>[];
    if (list.isEmpty) return [0, 0, 0, 0, 0];
    final counts = List<int>.filled(5, 0);
    for (final r in list) {
      final idx = (5 - r.rating.round()).clamp(0, 4);
      counts[idx]++;
    }
    return counts.map((c) => ((c / list.length) * 100).round()).toList();
  }
  
  void seedReviews(String courtId, List<Review> list) {
    _reviews.putIfAbsent(courtId, () => List.from(list));
  }
  
  void addReview(String courtId, Review review) {
    _reviews.putIfAbsent(courtId, () => []);
    _reviews[courtId]!.insert(0, review);
    notifyListeners();
  }

  // --- AUTENTICACIÓN ---
  Future<bool> login(String email, String password) async {
    final user = await dbHelper.login(email, password);
    if (user != null) {
      idUsuario = user['id_usuario'];
      tipoUsuario = user['tipo_usuario'];
      idSede = user['id_sede'];
      nombre = '${user['nombre']} ${user['apellido']}';
      statusPhrase = user['descripcion_perfil'] ?? 'Listo para jugar ⚽';
      
      final fotoUrl = user['foto_perfil_url']?.toString();
      if (fotoUrl != null) {
        if (fotoUrl.startsWith('avatar:')) {
          avatarIndex = int.tryParse(fotoUrl.split(':')[1]) ?? 0;
          fotoPerfilPath = null; 
        } else {
          fotoPerfilPath = fotoUrl; 
        }
      }
      
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> register(String nom, String ape, String email, String password, String tipo, {String? nombreSede}) async {
    try {
      int? nuevoIdSede;
      if (tipo == 'Sede') {
        nuevoIdSede = await dbHelper.crearSede(nombreSede ?? 'Mi Sede', 'Quillabamba');
      }
      final id = await dbHelper.registerUser(nom, ape, email, password, tipo, idSede: nuevoIdSede);
      return id > 0;
    } catch (e) {
      return false; 
    }
  }

  void logout() {
    idUsuario = null;
    tipoUsuario = 'Cliente';
    idSede = null;
    nombre = 'Jugador';
    fotoPerfilPath = null;
    avatarIndex = 0;
    reservasCliente.clear();
    reservasSede.clear();
    _reviews.clear();
    notifyListeners();
  }

  // --- PERFIL ---
  Future<void> updateProfile({required String name, required String phrase}) async {
    if (idUsuario == null) return;
    nombre = name;
    statusPhrase = phrase;
    final currentAvatar = fotoPerfilPath ?? 'avatar:$avatarIndex';
    await dbHelper.updateProfile(idUsuario!, name, phrase, currentAvatar);
    notifyListeners();
  }

  Future<void> setAvatar(int i) async {
    avatarIndex = i;
    fotoPerfilPath = null; 
    if (idUsuario != null) {
      await dbHelper.updateProfile(idUsuario!, nombre, statusPhrase, 'avatar:$i');
    }
    notifyListeners();
  }

  Future<void> actualizarFotoPerfil(String path) async {
    if (idUsuario == null) return;
    fotoPerfilPath = path;
    await dbHelper.updateProfile(idUsuario!, nombre, statusPhrase, path);
    notifyListeners();
  }

  // --- DATOS ---
  Future<void> cargarDatos() async {
    if (idUsuario == null) return;
    if (tipoUsuario == 'Cliente') {
      await cargarReservasCliente();
    } else {
      await cargarReservasSede();
    }
  }

  Future<void> cargarReservasCliente() async {
    final data = await dbHelper.obtenerReservasCliente(idUsuario!);
    reservasCliente.clear();

    for (var row in data) {
      final court = Court(
        id: row['id_sede'].toString(), 
        sede: row['nombre_sede'] ?? 'Sede',
        ciudad: row['ciudad'] ?? 'Ciudad',
        direccion: row['direccion'] ?? 'Direccion',
        rating: 5.0,
        emoji: '⚽',
        fields: [],
      );
      
      final field = Field(
        id: row['id_cancha'].toString(),
        name: row['nombre_cancha'] ?? 'Cancha ${row['id_cancha']}',
        sports: {Sports.futbol}, 
        surface: row['tipo_superficie'] ?? 'Grass',
        pricePerHour: (row['precio_hora'] as num?)?.toDouble() ?? 0.0,
      );

      final startStr = row['hora_inicio'].toString().split(':').first;
      final endStr = row['hora_fin'].toString().split(':').first;
      final hIni = int.tryParse(startStr) ?? 0;
      final hFin = int.tryParse(endStr) ?? 0;

      reservasCliente.add(Reservation(
        id: row['id_reserva'],
        court: court,
        field: field,
        date: DateTime.parse(row['fecha_reserva']),
        start: row['hora_inicio'].toString().substring(0, 5),
        end: row['hora_fin'].toString().substring(0, 5),
        hours: hFin - hIni,
        total: (row['total'] as num?)?.toDouble() ?? 0.0,
        payment: paymentFromString(row['metodo_pago']),
        estado: row['estado'],
        tieneResena: (row['tiene_resena'] as int) > 0,
      ));
    }
    notifyListeners();
  }

  Future<void> cargarReservasSede() async {
    if (idSede == null) return;
    reservasSede = await dbHelper.obtenerReservasSede(idSede!);
    notifyListeners();
  }

  // --- CREAR RESERVA ---
  Future<String?> crearReserva(Reservation r, int idMetodo) async {
    if (idUsuario == null) return "No hay sesión activa";
    
    final fechaStr = "${r.date.year}-${r.date.month.toString().padLeft(2, '0')}-${r.date.day.toString().padLeft(2, '0')}";
    final hIniStr = '${r.start}:00';
    final hFinStr = '${r.end}:00';
    final idCanchaReal = int.tryParse(r.field.id.split('-').first) ?? 1;

    try {
      await dbHelper.crearReservaConPago(
        idUsuario: idUsuario!,
        idCancha: idCanchaReal, 
        fecha: fechaStr,
        horaInicio: hIniStr,
        horaFin: hFinStr,
        monto: r.total,
        idMetodo: idMetodo,
      );
      await cargarReservasCliente();
      return null; 
    } catch (e) {
      if (e.toString().contains('HORARIO_OCUPADO')) {
        return "El horario ya fue reservado por otra persona.";
      }
      return "Error al guardar: $e";
    }
  }

  Future<void> cancelarReserva(int idReserva) async {
    await dbHelper.cancelarReserva(idReserva);
    await cargarReservasCliente();
  }

  Future<void> eliminarReserva(int idReserva) async {
    await dbHelper.eliminarReserva(idReserva);
    await cargarReservasCliente();
  }

  Future<String?> agregarResena(int idReserva, String idCancha, int calificacion, String comentario) async {
    if (idUsuario == null) return "No hay sesión activa";
    try {
      await dbHelper.crearResena(idReserva, calificacion, comentario);
      await cargarReservasCliente();

      final avatar = kAvatars[avatarIndex];
      addReview(idCancha, Review(
        userName: nombre,
        avatarEmoji: avatar.emoji,
        avatarColor: avatar.color,
        rating: calificacion.toDouble(),
        comment: comentario,
        createdAt: DateTime.now(),
      ));
      return null;
    } catch (e) {
      return "Error: $e";
    }
  }

  // --- ADMIN SEDE CONFIGURACIÓN ---
  Future<Map<String, dynamic>?> obtenerMiSede() async {
    if (idSede == null) return null;
    return await dbHelper.obtenerSede(idSede!);
  }

  // 👈 ACTUALIZADO CON CIUDAD
  Future<void> actualizarMiSede(String nombreSede, String direccion, String ciudad, String telefono, String apertura, String cierre, String dias, {String? imagenPath}) async {
    if (idSede == null) return;
    await dbHelper.actualizarSede(idSede!, nombreSede, direccion, ciudad, telefono, apertura, cierre, dias, imagenPath);
    notifyListeners();
  }

  // --- ADMIN CANCHAS ---
  Future<void> crearCanchaAdmin(String nombre, String superficie, int capacidad, double precio, bool techada, List<int> deportes) async {
    if (idSede == null) return;
    await dbHelper.crearCancha(idSede!, nombre, superficie, capacidad, precio, techada ? 1 : 0, deportes);
    await cargarReservasSede();
  }

  Future<void> actualizarCanchaAdmin(int idCancha, String nombre, int capacidad, double precio, String estado, List<int> deportes) async {
    await dbHelper.actualizarCancha(idCancha, nombre, capacidad, precio, estado, deportes);
    await cargarReservasSede();
  }

  Future<void> desactivarCanchaAdmin(int idCancha) async {
    await dbHelper.desactivarCancha(idCancha);
    notifyListeners();
  }

  Future<void> eliminarCanchaAdmin(int idCancha) async {
    await dbHelper.eliminarCancha(idCancha);
    await cargarReservasSede();
    notifyListeners();
  }
}

final AppState appState = AppState();