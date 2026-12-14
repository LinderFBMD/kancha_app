import 'package:flutter/material.dart';

/// Franja del día para filtrar/agrupar horarios. [from] incluido, [to] excluido.
class Franja {
  final String id;
  final String label;
  final IconData icon;
  final int from;
  final int to;

  const Franja(this.id, this.label, this.icon, this.from, this.to);

  /// '06-07' -> true si la hora de inicio cae dentro de la franja.
  bool containsSlot(String slot) {
    final h = int.parse(slot.split('-').first);
    return h >= from && h < to;
  }

  String get rangeLabel => '$from–${to}h';
}

const List<Franja> kFranjas = [
  Franja('manana', 'Mañana', Icons.wb_sunny_outlined, 6, 12),
  Franja('tarde', 'Tarde', Icons.wb_twilight, 12, 18),
  Franja('noche', 'Noche', Icons.nightlight_outlined, 18, 23),
];

/// true si la franja ya empezó (solo aplica a hoy). Días anteriores: siempre pasada.
bool isSlotPast(DateTime day, String slot) {
  final n = DateTime.now();
  final today = DateTime(n.year, n.month, n.day);
  final d = DateTime(day.year, day.month, day.day);
  if (d.isAfter(today)) return false;
  if (d.isBefore(today)) return true;
  return int.parse(slot.split('-').first) < n.hour;
}