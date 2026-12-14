import '../core/formatters.dart';

class Field {
  final String id;
  final String name;
  final Set<String> sports;
  final String surface;
  final double pricePerHour;

  /// fecha (yyyy-MM-dd) -> franjas ocupadas
  final Map<String, Set<String>> _booked;

  Field({
    required this.id,
    required this.name,
    required this.sports,
    required this.surface,
    required this.pricePerHour,
    Map<String, Set<String>>? booked,
  }) : _booked = booked ?? {};

  bool isFreeAt(DateTime day, String slot) =>
      !(_booked[dateKey(day)]?.contains(slot) ?? false);

  bool isBooked(DateTime day, String slot) => !isFreeAt(day, slot);

  void book(DateTime day, Iterable<String> slots) {
    _booked.putIfAbsent(dateKey(day), () => <String>{}).addAll(slots);
  }

  String get sportsLabel => sports.join(' · ');
}