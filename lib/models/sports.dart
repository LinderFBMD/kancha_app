class Sports {
  static const String futbol = 'Fútbol';
  static const String voley = 'Vóley';
  static const String basquet = 'Básquet';

  static const List<String> all = [futbol, voley, basquet];

  static String emoji(String sport) {
    switch (sport) {
      case futbol:
        return '⚽';
      case voley:
        return '🏐';
      case basquet:
        return '🏀';
      default:
        return '🏅';
    }
  }
}
