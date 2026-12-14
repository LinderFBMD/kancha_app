import 'court.dart';
import 'field.dart';

enum PaymentMethod { yape, tarjeta, efectivo }

String paymentLabel(PaymentMethod p) {
  switch (p) {
    case PaymentMethod.yape: return 'Yape';
    case PaymentMethod.tarjeta: return 'Tarjeta';
    case PaymentMethod.efectivo: return 'Efectivo';
  }
}

PaymentMethod paymentFromString(String? s) {
  if (s == 'Yape') return PaymentMethod.yape;
  if (s == 'Tarjeta') return PaymentMethod.tarjeta;
  return PaymentMethod.efectivo;
}

class Reservation {
  final int id; // ID real de la BD
  final Court court;
  final Field field;
  final DateTime date;
  final String start;
  final String end;
  final int hours;
  final double total;
  final PaymentMethod payment;
  final String estado; // Confirmada, Cancelada, etc.
  final bool tieneResena;

  Reservation({
    required this.id,
    required this.court,
    required this.field,
    required this.date,
    required this.start,
    required this.end,
    required this.hours,
    required this.total,
    required this.payment,
    this.estado = 'Confirmada',
    this.tieneResena = false,
  });
}