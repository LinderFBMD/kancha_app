import 'package:flutter_test/flutter_test.dart';
import 'package:kancha0/models/field.dart';

void main() {
  group('Pruebas de Lógica de Canchas', () {
    
    test('Una cancha está libre por defecto y se puede ocupar', () {
      // 1. PREPARAR
      final cancha = Field(
        id: '1', 
        name: 'Cancha 1', 
        sports: {'Fútbol'}, 
        surface: 'Sintética', 
        pricePerHour: 50.0,
      );
      final hoy = DateTime.now();

      // 2. VERIFICAR (Antes)
      expect(cancha.isFreeAt(hoy, '18-19'), isTrue);

      // 3. ACTUAR
      cancha.book(hoy, ['18-19']);

      // 4. VERIFICAR (Después)
      expect(cancha.isFreeAt(hoy, '18-19'), isFalse);
    });

    test('El recargo nocturno (+5) se aplica desde las 18:00', () {
      // Simulamos la lógica del BookingPage
      double calcularTotal(double precioBase, int horaInicio, int horaFin) {
        double sum = 0;
        for (int h = horaInicio; h < horaFin; h++) {
          if (h >= 18) {
            sum += (precioBase + 5.0); // Recargo nocturno
          } else {
            sum += precioBase;
          }
        }
        return sum;
      }

      // 17:00 a 18:00 (1 hora normal)
      expect(calcularTotal(50.0, 17, 18), 50.0);
      
      // 17:00 a 19:00 (1 hora normal + 1 hora con recargo)
      expect(calcularTotal(50.0, 17, 19), 105.0); // 50 + 55
      
      // 18:00 a 20:00 (2 horas con recargo)
      expect(calcularTotal(50.0, 18, 20), 110.0); // 55 + 55
    });

  });
}