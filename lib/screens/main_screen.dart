import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../state/app_state.dart';
import 'home_tab.dart';
import 'mis_reservas_tab.dart';
import 'perfil_tab.dart';
import '../widgets/chat_bot_sheet.dart'; // 👈 NUEVO IMPORT

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _index = 0;

  static const List<Widget> _tabs = [
    HomeTab(),
    MisReservasTab(),
    PerfilTab(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      appState.cargarDatos(); // Carga las reservas del usuario logueado
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(child: IndexedStack(index: _index, children: _tabs)),
      
      // 👈 NUEVO BOTÓN FLOTANTE PARA EL CHATBOT
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (_) => const ChatBotSheet(),
          );
        },
        backgroundColor: KColors.primary,
        child: const Icon(Icons.smart_toy_outlined, color: Colors.white),
      ),

      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        backgroundColor: Colors.white,
        indicatorColor: KColors.primaryLight,
        elevation: 4,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home, color: KColors.primary), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month, color: KColors.primary), label: 'Mi actividad'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person, color: KColors.primary), label: 'Perfil'),
        ],
      ),
    );
  }
}