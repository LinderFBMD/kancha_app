import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/app_colors.dart';
import '../state/app_state.dart';
import '../data/database_helper.dart';
import '../services/gemini_service.dart';

class GestionCanchasTab extends StatefulWidget {
  const GestionCanchasTab({super.key});

  @override
  State<GestionCanchasTab> createState() => _GestionCanchasTabState();
}

class _GestionCanchasTabState extends State<GestionCanchasTab> {
  List<Map<String, dynamic>> _canchas = [];
  List<Map<String, dynamic>> _deportesDisponibles = [];
  bool _isLoading = true;

  final _geminiService = GeminiService();

  @override
  void initState() {
    super.initState();
    _initData();
  }

  Future<void> _initData() async {
    if (appState.idSede == null) return;
    setState(() => _isLoading = true);
    
    try {
      _deportesDisponibles = await DatabaseHelper.instance.obtenerDeportes();
      _canchas = await DatabaseHelper.instance.obtenerCanchasSede(appState.idSede!);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showAddCourtDialog(BuildContext context) {
    final nombreCtrl = TextEditingController();
    final capacidadCtrl = TextEditingController(text: "10");
    final precioCtrl = TextEditingController();
    String superficie = 'Sintética';
    bool techada = false;
    List<int> deportesSeleccionados = [];
    bool isAnalyzing = false; 

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Row(
            children: [
              const Expanded(child: Text('Nueva Cancha')),
              Tooltip(
                message: 'Autocompletar con foto',
                child: IconButton(
                  icon: isAnalyzing 
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.amber))
                      : const Icon(Icons.auto_awesome, color: Colors.amber),
                  onPressed: isAnalyzing ? null : () async {
                    final ImagePicker picker = ImagePicker();
                    
                    final ImageSource? source = await showModalBottomSheet<ImageSource>(
                      context: context,
                      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                      builder: (bottomSheetContext) => SafeArea(
                        child: Wrap(
                          children: [
                            ListTile(
                              leading: const Icon(Icons.photo_library, color: KColors.primary),
                              title: const Text('Elegir de la galería'),
                              onTap: () => Navigator.pop(bottomSheetContext, ImageSource.gallery),
                            ),
                            ListTile(
                              leading: const Icon(Icons.photo_camera, color: KColors.primary),
                              title: const Text('Tomar una foto con la cámara'),
                              onTap: () => Navigator.pop(bottomSheetContext, ImageSource.camera),
                            ),
                          ],
                        ),
                      ),
                    );

                    if (source == null) return;

                    final XFile? image = await picker.pickImage(source: source, imageQuality: 70);
                    if (image == null) return;

                    setStateDialog(() => isAnalyzing = true);

                    try {
                      final bytes = await image.readAsBytes();
                      final data = await _geminiService.analizarImagenCancha(bytes);

                      setStateDialog(() {
                        nombreCtrl.text = data['nombre']?.toString() ?? '';
                        capacidadCtrl.text = (data['capacidad'] ?? 10).toString();
                        
                        final supIA = data['superficie']?.toString() ?? 'Sintética';
                        superficie = ['Sintética', 'Pasto natural', 'Loza de cemento'].contains(supIA) 
                            ? supIA : 'Sintética';
                            
                        techada = data['techada'] ?? false;
                        
                        final nombresDeportes = List<String>.from(data['deportes'] ?? []);
                        deportesSeleccionados = _deportesDisponibles
                            .where((d) => nombresDeportes.contains(d['nombre_deporte']))
                            .map((d) => d['id_deporte'] as int)
                            .toList();
                      });
                      
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('¡Datos extraídos por la IA exitosamente!'), backgroundColor: Colors.green),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Error al analizar foto: $e'), backgroundColor: Colors.red),
                        );
                      }
                    } finally {
                      setStateDialog(() => isAnalyzing = false);
                    }
                  },
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(controller: nombreCtrl, decoration: const InputDecoration(labelText: 'Nombre de la Cancha (Ej. Principal)')),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: superficie,
                  items: ['Sintética', 'Pasto natural', 'Loza de cemento'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                  onChanged: (v) => setStateDialog(() => superficie = v!),
                  decoration: const InputDecoration(labelText: 'Superficie'),
                ),
                const SizedBox(height: 12),
                TextField(controller: capacidadCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Capacidad (personas)')),
                const SizedBox(height: 12),
                TextField(controller: precioCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Precio por hora (S/)')),
                const SizedBox(height: 12),
                SwitchListTile(
                  title: const Text('¿Está techada?'),
                  value: techada,
                  onChanged: (v) => setStateDialog(() => techada = v),
                  contentPadding: EdgeInsets.zero,
                ),
                const SizedBox(height: 8),
                const Text('Deportes permitidos:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _deportesDisponibles.map((dep) {
                    final id = dep['id_deporte'] as int;
                    final nombre = dep['nombre_deporte'] as String;
                    return FilterChip(
                      label: Text(nombre),
                      selected: deportesSeleccionados.contains(id),
                      onSelected: (sel) {
                        setStateDialog(() {
                          if (sel) {
                            deportesSeleccionados.add(id);
                          } else {
                            deportesSeleccionados.remove(id);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            FilledButton(
              onPressed: () async {
                final precio = double.tryParse(precioCtrl.text) ?? 0;
                final capacidad = int.tryParse(capacidadCtrl.text) ?? 10;
                final nombre = nombreCtrl.text.trim().isEmpty ? 'Cancha sin nombre' : nombreCtrl.text.trim();
                
                if (precio <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ingresa un precio válido')));
                  return;
                }
                if (deportesSeleccionados.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Selecciona al menos un deporte')));
                  return;
                }

                await appState.crearCanchaAdmin(nombre, superficie, capacidad, precio, techada, deportesSeleccionados);
                
                if (ctx.mounted) Navigator.pop(ctx);
                _initData();
              },
              child: const Text('Crear'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showDeleteConfirmation(BuildContext context, Map<String, dynamic> cancha) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('¿Eliminar cancha?'),
        content: Text('Estás a punto de borrar permanentemente "${cancha['nombre']}". Se perderá todo el historial de reservas y pagos asociados a esta cancha. Esta acción no se puede deshacer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sí, eliminar'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await appState.eliminarCanchaAdmin(cancha['id_cancha']);
      _initData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KColors.background,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddCourtDialog(context),
        backgroundColor: KColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Nueva Cancha', style: TextStyle(color: Colors.white)),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text('Gestión de Canchas', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: KColors.textDark)),
          ),
          Expanded(
            child: _isLoading 
              ? const Center(child: CircularProgressIndicator())
              : _canchas.isEmpty
                  ? const Center(child: Text('No tienes canchas registradas', style: TextStyle(color: KColors.textMuted)))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                      itemCount: _canchas.length,
                      itemBuilder: (context, i) {
                        final c = _canchas[i];
                        final inactiva = c['estado'] == 'Inactiva';
                        
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          clipBehavior: Clip.antiAlias,
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(16),
                            leading: CircleAvatar(
                              backgroundColor: KColors.primaryLight,
                              child: const Icon(Icons.sports_soccer, color: KColors.primary),
                            ),
                            title: Text(c['nombre'] ?? 'Cancha', style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text('${c['tipo_superficie']} · Cap: ${c['capacidad']}\nS/ ${c['precio_hora']} / hora · Estado: ${c['estado']}'),
                            isThreeLine: true,
                            trailing: PopupMenuButton<String>(
                              onSelected: (v) async {
                                if (v == 'editar') {
                                  _showEditDialog(context, c);
                                } else if (v == 'desactivar') {
                                  await appState.desactivarCanchaAdmin(c['id_cancha']);
                                  _initData();
                                } else if (v == 'eliminar') {
                                  _showDeleteConfirmation(context, c);
                                }
                              },
                              itemBuilder: (context) => [
                                const PopupMenuItem(value: 'editar', child: Text('Editar')),
                                if (!inactiva) 
                                  const PopupMenuItem(
                                    value: 'desactivar', 
                                    child: Text('Desactivar', style: TextStyle(color: Colors.orange))
                                  ),
                                const PopupMenuItem(
                                  value: 'eliminar', 
                                  child: Text('Eliminar', style: TextStyle(color: Colors.red))
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(BuildContext context, Map<String, dynamic> cancha) async {
    final List<int> currentDeportes = await DatabaseHelper.instance.obtenerDeportesDeCancha(cancha['id_cancha']);
    if (!context.mounted) return;

    final nombreCtrl = TextEditingController(text: cancha['nombre']);
    final capacidadCtrl = TextEditingController(text: cancha['capacidad'].toString());
    final precioCtrl = TextEditingController(text: cancha['precio_hora'].toString());
    String estado = cancha['estado'];
    List<int> deportesSeleccionados = List.from(currentDeportes);

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Text('Editar ${cancha['nombre']}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(controller: nombreCtrl, decoration: const InputDecoration(labelText: 'Nombre')),
                const SizedBox(height: 12),
                TextField(controller: capacidadCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Capacidad')),
                const SizedBox(height: 12),
                TextField(controller: precioCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Precio por hora (S/)')),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: estado,
                  items: ['Disponible', 'Mantenimiento', 'Evento', 'Inactiva'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                  onChanged: (v) => setStateDialog(() => estado = v!),
                  decoration: const InputDecoration(labelText: 'Estado'),
                ),
                const SizedBox(height: 16),
                const Text('Deportes permitidos:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _deportesDisponibles.map((dep) {
                    final id = dep['id_deporte'] as int;
                    final nombre = dep['nombre_deporte'] as String;
                    return FilterChip(
                      label: Text(nombre),
                      selected: deportesSeleccionados.contains(id),
                      onSelected: (sel) {
                        setStateDialog(() {
                          if (sel) {
                            deportesSeleccionados.add(id);
                          } else {
                            deportesSeleccionados.remove(id);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            FilledButton(
              onPressed: () async {
                final precio = double.tryParse(precioCtrl.text) ?? cancha['precio_hora'];
                final capacidad = int.tryParse(capacidadCtrl.text) ?? cancha['capacidad'];
                
                if (deportesSeleccionados.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Debe tener al menos un deporte')));
                  return;
                }

                await appState.actualizarCanchaAdmin(
                  cancha['id_cancha'], 
                  nombreCtrl.text, 
                  capacidad, 
                  precio, 
                  estado, 
                  deportesSeleccionados
                );
                
                if (ctx.mounted) Navigator.pop(ctx);
                _initData();
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }
}