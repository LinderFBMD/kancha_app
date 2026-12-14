// lib/services/gemini_service.dart
import 'dart:convert'; // 👈 Para usar jsonDecode
import 'dart:typed_data'; // 👈 Para usar Uint8List

import 'package:google_generative_ai/google_generative_ai.dart';

class GeminiService {
  // La clave de API se inyectará desde main.dart o donde la definas.
  // Por ahora, la dejamos como un placeholder que cambiarás.
    static const String apiKey = String.fromEnvironment('GEMINI_API_KEY');

  // Modelo para el chat (rápido y económico)
  late final GenerativeModel _chatModel;
  // Modelo para análisis de imágenes (multimodal)
  late final GenerativeModel _visionModel;

  GeminiService() {
    _chatModel = GenerativeModel(
      model: 'gemini-3.5-flash-lite', // Modelo actual recomendado[reference:2]
      apiKey: apiKey,
      // Instrucción de sistema para darle personalidad al bot
      systemInstruction: Content.system(
        'Eres el asistente virtual oficial de "Kancha", una app para reservar canchas deportivas. '
        'Tu objetivo es guiar al usuario en el uso de la interfaz. '
        'Conocimiento de la app:\n'
        '- Pestaña Home: Pueden buscar por sede/distrito, filtrar por día, horario (Mañana/Tarde/Noche) y deporte.\n'
        '- Reserva: Se elige hora de inicio y fin. Pagos: Yape, Tarjeta o Efectivo. *Hay un recargo de S/ 5 por hora después de las 18:00 (noche).*\n'
        '- Mi Actividad: Ver reservas, cancelar reservas confirmadas y dejar reseñas.\n'
        '- Perfil: Cambiar foto, avatar o frase personal.\n'
        'Reglas: Responde en español, tono amigable, máximo 3 frases. Si te preguntan algo externo a la app, di amablemente que solo ayudas con dudas de Kancha.',
      ),
    );

    _visionModel = GenerativeModel(
      model: 'gemini-3.5-flash-lite', // El mismo modelo soporta visión
      apiKey: apiKey,
    );
  }

  /// Inicia una sesión de chat para mantener el contexto de la conversación.
  ChatSession startChat() {
    return _chatModel.startChat();
  }

  /// Envía un mensaje y recibe la respuesta en streaming (pedacitos de texto).
  Stream<String> sendMessageStream(ChatSession session, String message) {
    final stream = session.sendMessageStream(Content.text(message));
    // Mapeamos los 'chunks' de respuesta a solo el texto
    return stream.map((response) => response.text ?? '');
  }

  /// Analiza una imagen y devuelve un mapa con los datos extraídos.
  Future<Map<String, dynamic>> analizarImagenCancha(
    List<int> imageBytes,
  ) async {
    const prompt = '''
      Analiza la imagen de esta cancha deportiva y extrae los siguientes datos.
      Devuelve ÚNICAMENTE un objeto JSON válido, sin texto adicional ni markdown.
      El JSON debe tener esta estructura exacta:
      {
        "nombre": "Un nombre descriptivo para la cancha (ej. 'Cancha Sintética Techada 1')",
        "superficie": "Una de estas opciones exactas: 'Sintética', 'Pasto natural', 'Loza de cemento'",
        "capacidad": (un número entero estimado de personas, ej. 10),
        "techada": (true si tiene techo o malla, false si no),
        "deportes": ["Una lista de deportes detectados, ej. ['Fútbol', 'Vóley']"]
      }
    ''';

    final content = [
      Content.multi([
        TextPart(prompt),
        DataPart('image/jpeg', Uint8List.fromList(imageBytes)),
      ]),
    ];

    try {
      final response = await _visionModel.generateContent(
        content,
        // Forzamos a que la respuesta sea un JSON[reference:3]
        generationConfig: GenerationConfig(
          responseMimeType: 'application/json',
        ),
      );

      final jsonString = response.text;
      if (jsonString == null || jsonString.isEmpty) {
        throw Exception("La IA no devolvió datos.");
      }

      // Convertimos el texto JSON a un Mapa de Dart
      return jsonDecode(jsonString) as Map<String, dynamic>;
    } catch (e) {
      print("Error al analizar la imagen: $e");
      rethrow; // Propagamos el error para que la UI lo muestre
    }
  }
}
