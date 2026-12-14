import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../state/app_state.dart';
import 'sede_dashboard_tab.dart';
import 'gestion_canchas_tab.dart';
import 'configuracion_sede_tab.dart'; // <-- NUEVA PESTAÑA
import 'perfil_tab.dart'; 

class SedeMainScreen extends StatefulWidget {
  const SedeMainScreen({super.key});

  @override
  State<SedeMainScreen> createState() => _SedeMainScreenState();
}

class _SedeMainScreenState extends State<SedeMainScreen> {
  int _index = 0;

  static const List<Widget> _tabs = [
    SedeDashboardTab(),
    GestionCanchasTab(),
    ConfiguracionSedeTab(), // <-- AÑADIDA AQUÍ
    PerfilTab(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      appState.cargarDatos();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(child: IndexedStack(index: _index, children: _tabs)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        backgroundColor: Colors.white,
        indicatorColor: KColors.primaryLight,
        elevation: 4,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard, color: KColors.primary), label: 'Reservas'),
          NavigationDestination(icon: Icon(Icons.sports_soccer_outlined), selectedIcon: Icon(Icons.sports_soccer, color: KColors.primary), label: 'Canchas'),
          NavigationDestination(icon: Icon(Icons.store_outlined), selectedIcon: Icon(Icons.store, color: KColors.primary), label: 'Mi Sede'), // <-- NUEVO BOTÓN
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person, color: KColors.primary), label: 'Perfil'),
        ],
      ),
    );
  }
}