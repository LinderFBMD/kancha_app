import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import '../core/app_colors.dart';
import '../models/avatar_option.dart';
import '../state/app_state.dart';
import 'login_screen.dart';

class PerfilTab extends StatelessWidget {
  const PerfilTab({super.key});

  Future<void> _pickImage(ImageSource source) async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: source, imageQuality: 80);
    
    if (image != null) {
      final directory = await getApplicationDocumentsDirectory();
      final fileName = 'perfil_${appState.idUsuario}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final filePath = p.join(directory.path, fileName); 
      await image.saveTo(filePath); 
      await appState.actualizarFotoPerfil(filePath); 
    }
  }

  void _pickAvatar(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Elige tu foto de perfil', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: KColors.textDark)),
              const SizedBox(height: 16),
              
              ListTile(
                leading: const Icon(Icons.camera_alt, color: KColors.primary),
                title: const Text('Tomar foto con la cámara'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library, color: KColors.primary),
                title: const Text('Subir foto de mi galería'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickImage(ImageSource.gallery);
                },
              ),
              const Divider(),

              Wrap(
                spacing: 14,
                runSpacing: 14,
                alignment: WrapAlignment.center,
                children: [
                  for (int i = 0; i < kAvatars.length; i++)
                    GestureDetector(
                      onTap: () {
                        appState.setAvatar(i); 
                        Navigator.pop(sheetContext);
                      },
                      child: Container(
                        width: 64, height: 64,
                        decoration: BoxDecoration(
                          color: kAvatars[i].color,
                          shape: BoxShape.circle,
                          border: Border.all(color: i == appState.avatarIndex && appState.fotoPerfilPath == null ? KColors.textDark : Colors.transparent, width: 3),
                        ),
                        alignment: Alignment.center,
                        child: Text(kAvatars[i].emoji, style: const TextStyle(fontSize: 30)),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _editProfile(BuildContext context) {
    showDialog<void>(context: context, builder: (_) => const _EditProfileDialog());
  }

  void _logout(BuildContext context) {
    final navigator = Navigator.of(context, rootNavigator: true);
    
    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
    
    appState.logout();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final avatar = kAvatars[appState.avatarIndex];
        final hasImage = appState.fotoPerfilPath != null;
        final isSede = appState.tipoUsuario == 'Sede';

        Widget avatarWidget = hasImage 
            ? ClipOval(child: Image.file(File(appState.fotoPerfilPath!), width: 112, height: 112, fit: BoxFit.cover))
            : Text(avatar.emoji, style: const TextStyle(fontSize: 50));

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.soft(0.05), blurRadius: 10, offset: const Offset(0, 4))]),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    SizedBox(
                      height: 170,
                      child: Stack(
                        children: [
                          Positioned(
                            top: 0, left: 0, right: 0, height: 110,
                            child: Container(
                              decoration: BoxDecoration(gradient: LinearGradient(colors: [avatar.color, KColors.primaryDark], begin: Alignment.topLeft, end: Alignment.bottomRight)),
                            ),
                          ),
                          Positioned(
                            top: 54, left: 0, right: 0,
                            child: Center(
                              child: GestureDetector(
                                onTap: () => _pickAvatar(context),
                                child: Container(
                                  width: 112, height: 112,
                                  decoration: BoxDecoration(color: avatar.color, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 5)),
                                  alignment: Alignment.center,
                                  child: avatarWidget,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(appState.nombre, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: KColors.textDark)),
                    const SizedBox(height: 4),
                    Text(isSede ? 'Cuenta de Sede' : 'Cliente', style: const TextStyle(fontSize: 13, color: KColors.textMuted)),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => _editProfile(context),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Editar perfil'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    if (!isSede)
                      ListTile(
                        leading: const Icon(Icons.event_available_outlined, color: KColors.primary),
                        title: const Text('Reservas realizadas'),
                        trailing: Text('${appState.reservasCliente.length}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      ),
                    if (isSede)
                       ListTile(
                        leading: const Icon(Icons.monetization_on_outlined, color: KColors.primary),
                        title: const Text('Reservas recibidas'),
                        trailing: Text('${appState.reservasSede.length}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      ),
                    const Divider(height: 1, color: KColors.border),
                    ListTile(
                      leading: const Icon(Icons.logout, color: Colors.red),
                      title: const Text('Cerrar sesión', style: TextStyle(color: Colors.red)),
                      onTap: () => _logout(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _EditProfileDialog extends StatefulWidget {
  const _EditProfileDialog();
  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  late final TextEditingController _name;
  late final TextEditingController _phrase;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: appState.nombre);
    _phrase = TextEditingController(text: appState.statusPhrase);
  }

  @override
  void dispose() {
    _name.dispose();
    _phrase.dispose();
    super.dispose();
  }

  void _save() async {
    final name = _name.text.trim();
    await appState.updateProfile(
      name: name.isEmpty ? appState.nombre : name,
      phrase: _phrase.text.trim(),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: const Text('Editar perfil'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            maxLength: 24,
            decoration: const InputDecoration(labelText: 'Nombre', prefixIcon: Icon(Icons.person_outline)),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _phrase,
            maxLength: 80,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Frase de perfil', prefixIcon: Icon(Icons.format_quote)),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: KColors.primary),
          onPressed: _save,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}