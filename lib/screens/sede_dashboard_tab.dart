import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../state/app_state.dart';

class SedeDashboardTab extends StatelessWidget {
  const SedeDashboardTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final items = appState.reservasSede;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Panel de Control', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: KColors.textDark)),
                  const SizedBox(height: 4),
                  Text('Bienvenido, ${appState.nombre}', style: const TextStyle(color: KColors.textMuted)),
                ],
              ),
            ),
            Expanded(
              child: items.isEmpty
                  ? const Center(child: Text('No hay reservas registradas aún', style: TextStyle(color: KColors.textMuted)))
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (_, i) => _ReservationAdminCard(data: items[i]),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _ReservationAdminCard extends StatelessWidget {
  final Map<String, dynamic> data;
  const _ReservationAdminCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final isCancelada = data['estado'] == 'Cancelada';
    
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white, 
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.soft(0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Reserva #${data['id_reserva']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: isCancelada ? Colors.red.shade50 : Colors.green.shade50, borderRadius: BorderRadius.circular(8)),
                child: Text(data['estado'], style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: isCancelada ? Colors.red : Colors.green.shade800)),
              ),
            ],
          ),
          const Divider(height: 20),
          _row(Icons.person, 'Cliente: ${data['cliente_nombre']}'),
          _row(Icons.phone, 'Tel: ${data['cliente_tel'] ?? 'No registrado'}'),
          _row(Icons.sports_soccer, 'Cancha ${data['id_cancha']} (${data['tipo_superficie']})'),
          _row(Icons.calendar_today, '${data['fecha_reserva']} de ${data['hora_inicio'].toString().substring(0, 5)} a ${data['hora_fin'].toString().substring(0, 5)}'),
          _row(Icons.payment, 'Pago: ${data['nombre_metodo'] ?? 'N/A'} - S/ ${data['total'] ?? 0}'),
        ],
      ),
    );
  }

  Widget _row(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(icon, size: 16, color: KColors.textMuted),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13, color: KColors.textDark))),
        ],
      ),
    );
  }
}