import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../core/formatters.dart';

class EmptyState extends StatelessWidget {
  final DateTime day;
  final String slot;
  final Set<String> sports;
  final VoidCallback onClear;

  const EmptyState({
    super.key,
    required this.day,
    required this.slot,
    required this.sports,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final sportText = sports.isEmpty ? '' : ' de ${sports.join(", ")}';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.event_busy,
                  size: 48, color: Colors.grey.shade500),
            ),
            const SizedBox(height: 20),
            const Text(
              'No hay sedes disponibles',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              'No encontramos canchas$sportText libres el ${prettyDate(day)} de ${slotLabel(slot)}. Prueba con otro día, horario o deporte.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600, height: 1.4),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onClear,
              icon: const Icon(Icons.filter_alt_off_outlined),
              label: const Text('Limpiar filtros'),
              style: OutlinedButton.styleFrom(
                foregroundColor: KColors.primary,
                side: const BorderSide(color: KColors.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
