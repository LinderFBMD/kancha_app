import 'field.dart';

class Court {
  final String id;
  final String sede;
  final String ciudad;
  final String direccion;
  final double rating;
  final String emoji;
  final String imageUrl;
  final List<Field> fields;

  Court({
    required this.id,
    required this.sede,
    required this.ciudad,
    required this.direccion,
    required this.rating,
    required this.emoji,
    required this.fields,
    String? imageUrl,
  }) : imageUrl = imageUrl ??
            'https://picsum.photos/seed/kancha-$id/500/300';

  /// Todos los deportes que ofrece la sede (unión de sus canchas).
  Set<String> get sports {
    final s = <String>{};
    for (final f in fields) {
      s.addAll(f.sports);
    }
    return s;
  }

  /// Precio mínimo entre sus canchas.
  double get minPrice {
    if (fields.isEmpty) return 0;
    return fields.map((f) => f.pricePerHour).reduce((a, b) => a < b ? a : b);
  }

  bool hasSport(String sport) => fields.any((f) => f.sports.contains(sport));

  bool hasAnySport(Set<String> sportFilters) {
    if (sportFilters.isEmpty) return true;
    return fields.any((f) => f.sports.any(sportFilters.contains));
  }

  List<Field> fieldsFor(Set<String> sportFilters) {
    if (sportFilters.isEmpty) return fields;
    return fields.where((f) => f.sports.any(sportFilters.contains)).toList();
  }
}