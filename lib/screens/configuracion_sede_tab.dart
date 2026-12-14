import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import '../core/app_colors.dart';
import '../state/app_state.dart';

class ConfiguracionSedeTab extends StatefulWidget {
  const ConfiguracionSedeTab({super.key});
  @override
  State<ConfiguracionSedeTab> createState() => _ConfiguracionSedeTabState();
}

class _ConfiguracionSedeTabState extends State<ConfiguracionSedeTab> {
  final _nombreCtrl = TextEditingController(); 
  final _direccionCtrl = TextEditingController();
  final _ciudadCtrl = TextEditingController(); // 👈 NUEVO
  final _telefonoCtrl = TextEditingController();
  
  String _apertura = '08:00';
  String _cierre = '22:00';
  String _dias = 'Lunes a Domingo';
  String? _imagenPath;

  bool _isLoading = true;
  bool _isSaving = false;
  bool _isLocating = false; // 👈 NUEVO

  final List<String> _horas = List.generate(24, (i) => i.toString().padLeft(2, '0') + ':00');
  final List<String> _rangosDias = ['Lunes a Domingo', 'Lunes a Viernes', 'Lunes a Sábado', 'Sábados y Domingos'];

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    final sede = await appState.obtenerMiSede();
    if (!mounted) return;
    
    setState(() {
      if (sede != null) {
        _nombreCtrl.text = sede['nombre'] ?? '';
        _direccionCtrl.text = sede['direccion'] ?? '';
        _ciudadCtrl.text = sede['ciudad'] ?? ''; // 👈 NUEVO
        _telefonoCtrl.text = sede['telefono'] ?? '';
        _apertura = sede['hora_apertura'] ?? '08:00';
        _cierre = sede['hora_cierre'] ?? '22:00';
        _dias = sede['dias_atencion'] ?? 'Lunes a Domingo';
        _imagenPath = sede['imagen_url'];
      }
      _isLoading = false;
    });
  }

  Future<void> _pickImage() async {
    final ImageSource? source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (bottomSheetContext) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera, color: KColors.primary),
              title: const Text('Tomar foto con la cámara'),
              onTap: () => Navigator.pop(bottomSheetContext, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: KColors.primary),
              title: const Text('Elegir de la galería'),
              onTap: () => Navigator.pop(bottomSheetContext, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );

    if (source == null) return;

    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: source, imageQuality: 80);
    
    if (image != null) {
      final directory = await getApplicationDocumentsDirectory();
      final fileName = 'sede_${appState.idSede}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final filePath = p.join(directory.path, fileName);
      await image.saveTo(filePath);
      setState(() => _imagenPath = filePath);
    }
  }

  // 👈 NUEVA FUNCIÓN GPS
  Future<void> _obtenerUbicacionGPS() async {
    setState(() => _isLocating = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('El GPS está desactivado. Actívalo por favor.');
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('Permiso de ubicación denegado.');
        }
      }
      
      if (permission == LocationPermission.deniedForever) {
        throw Exception('Permiso denegado permanentemente. Ve a ajustes.');
      }

      final posicion = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      final placemarks = await Geocoding().placemarkFromCoordinates(posicion.latitude, posicion.longitude);

      if (placemarks.isNotEmpty) {
        final lugar = placemarks.first;
        final ciudad = lugar.locality ?? lugar.subAdministrativeArea ?? lugar.administrativeArea ?? 'Ubicación desconocida';
        final region = lugar.administrativeArea ?? '';
        
        setState(() {
          _ciudadCtrl.text = '$ciudad, $region';
        });
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ubicación obtenida con éxito'), backgroundColor: Colors.green));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceAll('Exception: ', '')), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  Future<void> _guardar() async {
    if (_nombreCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('El nombre de la sede no puede estar vacío'), backgroundColor: Colors.red));
      return;
    }

    setState(() => _isSaving = true);
    await appState.actualizarMiSede(
      _nombreCtrl.text.trim(), 
      _direccionCtrl.text, 
      _ciudadCtrl.text,
      _telefonoCtrl.text, 
      _apertura, 
      _cierre, 
      _dias, 
      imagenPath: _imagenPath
    );
    
    if (mounted) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Información guardada'), backgroundColor: Colors.green));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Configuración de mi Sede', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: KColors.textDark)),
          const SizedBox(height: 20),

          // FOTO DE LA SEDE
          Center(
            child: GestureDetector(
              onTap: _pickImage,
              child: Container(
                width: 150, height: 100,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(12),
                  image: _imagenPath != null ? DecorationImage(image: FileImage(File(_imagenPath!)), fit: BoxFit.cover) : null,
                ),
                child: _imagenPath == null ? const Icon(Icons.add_a_photo, size: 40, color: Colors.grey) : null,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Center(child: Text('Foto de la Sede (para clientes)', style: TextStyle(fontSize: 12, color: Colors.grey))),
          
          const SizedBox(height: 24),
          _buildField('Nombre de la Sede', Icons.storefront_outlined, _nombreCtrl),
          const SizedBox(height: 16),
          
          _buildField('Dirección exacta (calle/ref.)', Icons.location_on_outlined, _direccionCtrl),
          const SizedBox(height: 16),
          
          // 👈 NUEVO CAMPO CIUDAD CON GPS
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildField('Ciudad / Región', Icons.map_outlined, _ciudadCtrl),
              ),
              const SizedBox(width: 8),
              Container(
                height: 56,
                decoration: BoxDecoration(
                  color: KColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IconButton(
                  icon: _isLocating 
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: KColors.primary))
                      : const Icon(Icons.my_location, color: KColors.primary),
                  tooltip: 'Obtener ubicación GPS',
                  onPressed: _isLocating ? null : _obtenerUbicacionGPS,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          _buildField('Teléfono de contacto', Icons.phone_outlined, _telefonoCtrl, keyboard: TextInputType.phone),
          const SizedBox(height: 16),
          
          // HORARIOS
          Row(
            children: [
              Expanded(child: DropdownButtonFormField<String>(
                initialValue: _apertura,
                decoration: const InputDecoration(labelText: 'Hora Apertura', prefixIcon: Icon(Icons.access_time)),
                items: _horas.map((h) => DropdownMenuItem(value: h, child: Text(h))).toList(),
                onChanged: (v) => setState(() => _apertura = v!),
              )),
              const SizedBox(width: 16),
              Expanded(child: DropdownButtonFormField<String>(
                initialValue: _cierre,
                decoration: const InputDecoration(labelText: 'Hora Cierre', prefixIcon: Icon(Icons.access_time_filled)),
                items: _horas.map((h) => DropdownMenuItem(value: h, child: Text(h))).toList(),
                onChanged: (v) => setState(() => _cierre = v!),
              )),
            ],
          ),
          const SizedBox(height: 16),
          
          // DÍAS
          DropdownButtonFormField<String>(
            initialValue: _dias,
            decoration: const InputDecoration(labelText: 'Días de atención', prefixIcon: Icon(Icons.calendar_month_outlined)),
            items: _rangosDias.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
            onChanged: (v) => setState(() => _dias = v!),
          ),
          
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _guardar,
              child: _isSaving ? const CircularProgressIndicator(color: Colors.white) : const Text('Guardar Cambios'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildField(String label, IconData icon, TextEditingController controller, {TextInputType? keyboard}) {
    return TextField(
      controller: controller,
      keyboardType: keyboard,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: KColors.primary),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      ),
    );
  }
}