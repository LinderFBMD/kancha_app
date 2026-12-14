import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../core/formatters.dart';
import '../models/reservation.dart';
import '../state/app_state.dart';
import '../widgets/add_review_dialog.dart'; // Lo crearemos abajo

class MisReservasTab extends StatelessWidget {
  const MisReservasTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final items = appState.reservasCliente;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text('Mi actividad', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: KColors.textDark)),
            ),
            Expanded(
              child: items.isEmpty
                  ? const Center(child: Text('Aún no tienes reservas', style: TextStyle(color: KColors.textMuted)))
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (_, i) => _ReservationCard(r: items[i]),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _ReservationCard extends StatelessWidget {
  final Reservation r;
  const _ReservationCard({required this.r});

  @override
  Widget build(BuildContext context) {
    final isCancelada = r.estado == 'Cancelada';
    
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.soft(0.05), blurRadius: 10, offset: const Offset(0, 4))]),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 50, height: 50,
                decoration: BoxDecoration(color: KColors.primaryLight, borderRadius: BorderRadius.circular(12)),
                alignment: Alignment.center,
                child: Text(isCancelada ? '🚫' : '⚽', style: const TextStyle(fontSize: 24)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.court.sede, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    Text('${r.field.name} · ${r.start} - ${r.end}', style: const TextStyle(color: KColors.textMuted, fontSize: 12.5)),
                    Text(prettyDate(r.date), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(money(r.total), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: KColors.primary)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: isCancelada ? Colors.red.shade50 : Colors.green.shade50, borderRadius: BorderRadius.circular(8)),
                    child: Text(r.estado, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: isCancelada ? Colors.red : Colors.green.shade800)),
                  ),
                ],
              ),
            ],
          ),
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (r.estado == 'Confirmada' && !r.tieneResena)
                TextButton.icon(
                  onPressed: () => showDialog(context: context, builder: (_) => AddReviewDialog(reservation: r)),
                  icon: const Icon(Icons.star, size: 18, color: Colors.amber),
                  label: const Text('Reseñar', style: TextStyle(color: Colors.amber)),
                ),
              if (r.estado == 'Confirmada')
                TextButton.icon(
                  onPressed: () => appState.cancelarReserva(r.id),
                  icon: const Icon(Icons.cancel_outlined, size: 18, color: Colors.orange),
                  label: const Text('Cancelar', style: TextStyle(color: Colors.orange)),
                ),
              if (isCancelada)
                TextButton.icon(
                  onPressed: () => appState.eliminarReserva(r.id),
                  icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                  label: const Text('Eliminar', style: TextStyle(color: Colors.red)),
                ),
            ],
          )
        ],
      ),
    );
  }
}