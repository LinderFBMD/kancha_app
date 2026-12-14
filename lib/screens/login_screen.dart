import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../state/app_state.dart';
import 'main_screen.dart';
import 'sede_main_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isLogin = true;
  bool _obscure = true;
  bool _isLoading = false;
  
  String _tipoRegistro = 'Cliente'; // 'Cliente' o 'Sede'

  final _name = TextEditingController();
  final _apellido = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _nombreNegocio = TextEditingController(); // Solo para Sedes

  @override
  void dispose() {
    _name.dispose();
    _apellido.dispose();
    _email.dispose();
    _pass.dispose();
    _nombreNegocio.dispose();
    super.dispose();
  }

  Future<void> _enter() async {
    final email = _email.text.trim();
    final pass = _pass.text.trim();
    
    if (email.isEmpty || pass.isEmpty) {
      _showError('Completa correo y contraseña');
      return;
    }

    setState(() => _isLoading = true);

    if (_isLogin) {
      final success = await appState.login(email, pass);
      if (success) {
        if (!mounted) return;
        if (appState.tipoUsuario == 'Sede') {
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const SedeMainScreen()));
        } else {
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MainScreen()));
        }
      } else {
        _showError('Credenciales incorrectas');
      }
    } else {
      final nom = _name.text.trim();
      final ape = _apellido.text.trim();
      if (nom.isEmpty || ape.isEmpty) {
        _showError('Ingresa tu nombre y apellido');
        setState(() => _isLoading = false);
        return;
      }
      if (_tipoRegistro == 'Sede' && _nombreNegocio.text.trim().isEmpty) {
        _showError('Ingresa el nombre de tu negocio');
        setState(() => _isLoading = false);
        return;
      }

      final success = await appState.register(
        nom, ape, email, pass, _tipoRegistro, 
        nombreSede: _tipoRegistro == 'Sede' ? _nombreNegocio.text.trim() : null
      );
      
      if (success) {
        final loginSuccess = await appState.login(email, pass);
        if (loginSuccess && mounted) {
          if (_tipoRegistro == 'Sede') {
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const SedeMainScreen()));
          } else {
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MainScreen()));
          }
        }
      } else {
        _showError('El correo ya está registrado o hubo un error');
      }
    }
    
    if (mounted) setState(() => _isLoading = false);
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }

  Widget _field({required TextEditingController controller, required String label, required IconData icon, bool obscure = false, TextInputType? keyboard, Widget? suffix}) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboard,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: KColors.textMuted),
        suffixIcon: suffix,
        filled: true,
        fillColor: KColors.background,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [KColors.primary, KColors.primaryDark], begin: Alignment.topCenter, end: Alignment.bottomCenter),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.sports_soccer, size: 64, color: Colors.white),
                    const SizedBox(height: 14),
                    const Text('KANCHA', style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: 3)),
                    const SizedBox(height: 28),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                      child: Column(
                        children: [
                          SegmentedButton<bool>(
                            segments: const [
                              ButtonSegment(value: true, label: Text('Iniciar sesión')),
                              ButtonSegment(value: false, label: Text('Registrarse')),
                            ],
                            selected: {_isLogin},
                            showSelectedIcon: false,
                            onSelectionChanged: (s) => setState(() => _isLogin = s.first),
                          ),
                          const SizedBox(height: 18),
                          
                          if (!_isLogin) ...[
                            // SELECTOR DE ROL
                            Row(
                              children: [
                                Expanded(
                                  child: RadioListTile<String>(
                                    title: const Text('Cliente', style: TextStyle(fontSize: 14)),
                                    value: 'Cliente',
                                    groupValue: _tipoRegistro,
                                    contentPadding: EdgeInsets.zero,
                                    dense: true,
                                    onChanged: (v) => setState(() => _tipoRegistro = v!),
                                  ),
                                ),
                                Expanded(
                                  child: RadioListTile<String>(
                                    title: const Text('Dueño', style: TextStyle(fontSize: 14)),
                                    value: 'Sede',
                                    groupValue: _tipoRegistro,
                                    contentPadding: EdgeInsets.zero,
                                    dense: true,
                                    onChanged: (v) => setState(() => _tipoRegistro = v!),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            _field(controller: _name, label: 'Nombre', icon: Icons.person_outline),
                            const SizedBox(height: 12),
                            _field(controller: _apellido, label: 'Apellido', icon: Icons.person_outline),
                            const SizedBox(height: 12),
                            if (_tipoRegistro == 'Sede') ...[
                              _field(controller: _nombreNegocio, label: 'Nombre del Negocio', icon: Icons.store_outlined),
                              const SizedBox(height: 12),
                            ],
                          ],
                          
                          _field(controller: _email, label: 'Correo electrónico', icon: Icons.mail_outline, keyboard: TextInputType.emailAddress),
                          const SizedBox(height: 12),
                          _field(
                            controller: _pass,
                            label: 'Contraseña',
                            icon: Icons.lock_outline,
                            obscure: _obscure,
                            suffix: IconButton(
                              icon: Icon(_obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: KColors.textMuted),
                              onPressed: () => setState(() => _obscure = !_obscure),
                            ),
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _enter,
                              child: _isLoading 
                                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : Text(_isLogin ? 'Iniciar sesión' : 'Crear cuenta'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}