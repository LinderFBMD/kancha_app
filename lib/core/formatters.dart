import 'constants.dart';

String dateKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String prettyDate(DateTime d) =>
    '${kDiasCortos[d.weekday - 1]} ${d.day} ${kMesesCortos[d.month - 1]}';

String _hourLabel(int h) {
  final period = h < 12 || h == 24 ? 'am' : 'pm';
  int h12 = h % 12;
  if (h12 == 0) h12 = 12;
  return '$h12$period';
}

/// '06-07' -> '6am - 7am'
String slotLabel(String slot) {
  final p = slot.split('-');
  return '${_hourLabel(int.parse(p[0]))} - ${_hourLabel(int.parse(p[1]))}';
}

String money(double v) => 'S/ ${v.toStringAsFixed(0)}';

/// Tiempo relativo para reseñas ("Hace 5 min", "Hace 2 h", etc.)
String relativeTime(DateTime dt) {
  final diff = DateTime.now().difference(dt);
  if (diff.inSeconds < 45) return 'Hace un momento';
  if (diff.inMinutes < 60) {
    final m = diff.inMinutes;
    return 'Hace $m ${m == 1 ? "minuto" : "minutos"}';
  }
  if (diff.inHours < 24) {
    final h = diff.inHours;
    return 'Hace $h ${h == 1 ? "hora" : "horas"}';
  }
  if (diff.inDays < 7) {
    final d = diff.inDays;
    return 'Hace $d ${d == 1 ? "día" : "días"}';
  }
  if (diff.inDays < 30) {
    final w = (diff.inDays / 7).floor();
    return 'Hace $w ${w == 1 ? "semana" : "semanas"}';
  }
  if (diff.inDays < 365) {
    final m = (diff.inDays / 30).floor();
    return 'Hace $m ${m == 1 ? "mes" : "meses"}';
  }
  final y = (diff.inDays / 365).floor();
  return 'Hace $y ${y == 1 ? "año" : "años"}';
}