const List<String> kDiasCortos = [
  'Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom',
];

const List<String> kMesesCortos = [
  'ENE', 'FEB', 'MAR', 'ABR', 'MAY', 'JUN',
  'JUL', 'AGO', 'SEPT', 'OCT', 'NOV', 'DIC',
];

/// Franjas de 1 hora: 06-07, 07-08, ... 22-23
final List<String> kTimeSlots = List.generate(17, (i) {
  final s = 6 + i;
  return '${s.toString().padLeft(2, '0')}-${(s + 1).toString().padLeft(2, '0')}';
});