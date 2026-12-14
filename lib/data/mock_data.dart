import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../models/court.dart';
import '../models/field.dart';
import '../models/review.dart';
import '../models/sports.dart';
import '../models/surfaces.dart';
import '../state/app_state.dart';

/// Helper: construye una URL de Unsplash con tamaño y crop consistentes.
String _unsplash(String id) =>
    'https://images.unsplash.com/$id?w=800&h=500&fit=crop&auto=format&q=80';

List<Court> buildMockCourts(DateTime hoy) {
  Map<String, Set<String>> b(Map<int, List<String>> byOffset) {
    final out = <String, Set<String>>{};
    byOffset.forEach((off, slots) {
      final d = DateTime(hoy.year, hoy.month, hoy.day + off);
      out[dateKey(d)] = slots.toSet();
    });
    return out;
  }

  return [
    Court(
      id: '1',
      sede: 'La Comuna',
      ciudad: 'Quillabamba',
      direccion: 'Av. Alameda 120',
      rating: 4.8,
      emoji: '⚽',
      imageUrl: _unsplash('photo-1529900748604-07564a03e7a6'),
      fields: [
        Field(
          id: '1-1',
          name: 'Cancha 1',
          sports: {Sports.futbol},
          surface: Surfaces.sintetico,
          pricePerHour: 50,
          booked: b({
            0: ['07-08', '18-19', '20-21'],
            1: ['19-20', '20-21'],
            2: ['18-19'],
          }),
        ),
        Field(
          id: '1-2',
          name: 'Cancha 2',
          sports: {Sports.futbol, Sports.voley},
          surface: Surfaces.natural,
          pricePerHour: 45,
          booked: b({
            0: ['08-09'],
            1: ['18-19'],
          }),
        ),
      ],
    ),
    Court(
      id: '2',
      sede: 'Centenario',
      ciudad: 'Echarate',
      direccion: 'Jr. Bolognesi 450',
      rating: 4.6,
      emoji: '🥅',
      imageUrl: _unsplash('photo-1517747614396-d21a78b850e8'),
      fields: [
        Field(
          id: '2-1',
          name: 'Cancha A',
          sports: {Sports.futbol},
          surface: Surfaces.natural,
          pricePerHour: 55,
          booked: b({
            0: ['19-20', '21-22'],
            1: ['18-19'],
            3: ['17-18', '18-19'],
          }),
        ),
        Field(
          id: '2-2',
          name: 'Cancha B',
          sports: {Sports.voley},
          surface: Surfaces.cemento,
          pricePerHour: 30,
          booked: b({
            0: ['17-18'],
          }),
        ),
      ],
    ),
    Court(
      id: '3',
      sede: 'El Mundialito',
      ciudad: 'Quillabamba',
      direccion: 'Sector Chaupimayo s/n',
      rating: 4.9,
      emoji: '⚽',
      imageUrl: _unsplash('photo-1431324155629-1a6deb1dec8d'),
      fields: [
        Field(
          id: '3-1',
          name: 'Cancha Sintética 1',
          sports: {Sports.futbol},
          surface: Surfaces.sintetico,
          pricePerHour: 60,
          booked: b({
            0: ['06-07', '18-19', '19-20'],
            2: ['20-21', '21-22'],
          }),
        ),
        Field(
          id: '3-2',
          name: 'Cancha Sintética 2',
          sports: {Sports.futbol},
          surface: Surfaces.sintetico,
          pricePerHour: 60,
          booked: b({
            0: ['20-21'],
          }),
        ),
      ],
    ),
    Court(
      id: '4',
      sede: 'La Bombonera',
      ciudad: 'Quillabamba',
      direccion: 'Av. Principal 800',
      rating: 4.7,
      emoji: '🏟️',
      imageUrl: _unsplash('photo-1551958219-acbc608c6377'),
      fields: [
        Field(
          id: '4-1',
          name: 'Estadio Mayor',
          sports: {Sports.futbol},
          surface: Surfaces.natural,
          pricePerHour: 150,
          booked: b({
            0: ['20-21', '22-23'],
            1: ['10-11'],
          }),
        ),
      ],
    ),
    Court(
      id: '5',
      sede: 'Arena Padel',
      ciudad: 'Quillabamba',
      direccion: 'Jr. Cusco 215',
      rating: 4.9,
      emoji: '🏀',
      imageUrl: _unsplash('photo-1546519638-68e109498ffc'),
      fields: [
        Field(
          id: '5-1',
          name: 'Pista 1',
          sports: {Sports.basquet},
          surface: Surfaces.parquet,
          pricePerHour: 45,
          booked: b({
            0: ['06-07', '08-09'],
            1: ['18-19', '19-20'],
          }),
        ),
        Field(
          id: '5-2',
          name: 'Pista 2',
          sports: {Sports.voley},
          surface: Surfaces.parquet,
          pricePerHour: 40,
          booked: b({
            0: ['18-19'],
          }),
        ),
      ],
    ),
    Court(
      id: '6',
      sede: 'Club Deportivo Sur',
      ciudad: 'Quillabamba',
      direccion: 'Av. Sur 340',
      rating: 4.5,
      emoji: '🏐',
      imageUrl: _unsplash('photo-1612872087720-bb876e2e67d1'),
      fields: [
        Field(
          id: '6-1',
          name: 'Cancha Central',
          sports: {Sports.voley},
          surface: Surfaces.ladrillo,
          pricePerHour: 40,
          booked: b({
            0: ['18-19'],
            4: ['16-17', '17-18'],
          }),
        ),
        Field(
          id: '6-2',
          name: 'Cancha 2',
          sports: {Sports.voley, Sports.basquet},
          surface: Surfaces.cemento,
          pricePerHour: 35,
          booked: b({
            0: ['17-18'],
          }),
        ),
      ],
    ),
    Court(
      id: '7',
      sede: 'Basquet Center',
      ciudad: 'Echarate',
      direccion: 'Jr. Lima 90',
      rating: 4.4,
      emoji: '🏀',
      imageUrl: _unsplash('photo-1519861531473-9200262188bf'),
      fields: [
        Field(
          id: '7-1',
          name: 'Cancha Techada',
          sports: {Sports.basquet},
          surface: Surfaces.parquet,
          pricePerHour: 55,
          booked: b({
            0: ['10-11', '16-17'],
            1: ['18-19'],
          }),
        ),
      ],
    ),
    Court(
      id: '8',
      sede: 'Polideportivo Municipal',
      ciudad: 'Quillabamba',
      direccion: 'Plaza de Armas s/n',
      rating: 4.2,
      emoji: '🏐',
      imageUrl: _unsplash('photo-1574629810360-7efbbe195018'),
      fields: [
        Field(
          id: '8-1',
          name: 'Losa Deportiva',
          sports: {Sports.voley, Sports.basquet, Sports.futbol},
          surface: Surfaces.cemento,
          pricePerHour: 35,
          booked: b({
            0: ['17-18', '18-19'],
            2: ['19-20'],
          }),
        ),
      ],
    ),
  ];
}

// ============================================================
// SEED DE RESEÑAS
// ============================================================

/// Genera 5 ratings que promedian exactamente `target` (redondeados a 0.5).
List<double> _seedRatingsFor(double target) {
  final ratings = <double>[];
  double remaining = target * 5;
  for (int i = 0; i < 5; i++) {
    final raw = remaining / (5 - i);
    final rounded = (raw * 2).round() / 2;
    final clamped = rounded.clamp(1.0, 5.0);
    ratings.add(clamped);
    remaining -= clamped;
  }
  return ratings;
}

void seedAllCourtsReviews(List<Court> courts) {
  final now = DateTime.now();

  final templates = <List<dynamic>>[
    [
      'Carlos Mendoza',
      '⚽',
      const Color(0xFF0F766E),
      'Excelente sede, muy bien mantenida. Las luces funcionan perfecto de noche.',
      2,
      4,
    ],
    [
      'Andrea Rojas',
      '🏀',
      const Color(0xFFEA580C),
      'Muy buena atención y las canchas están en óptimas condiciones.',
      5,
      10,
    ],
    [
      'Luis Paredes',
      '🎾',
      const Color(0xFF65A30D),
      'Buena sede, aunque el estacionamiento es pequeño. El servicio sí es puntual.',
      8,
      0,
    ],
    [
      'María Flores',
      '🥅',
      const Color(0xFF2563EB),
      'Reservé por la app y todo fue súper rápido. Las canchas impecables.',
      14,
      3,
    ],
    [
      'Diego Salazar',
      '🏆',
      const Color(0xFFCA8A04),
      'Volvería sin dudarlo. Buena iluminación y limpieza.',
      22,
      6,
    ],
  ];

  for (final c in courts) {
    if (appState.reviewsFor(c.id).isNotEmpty) continue;
    final ratings = _seedRatingsFor(c.rating);
    final reviews = <Review>[];
    for (int i = 0; i < templates.length && i < ratings.length; i++) {
      final t = templates[i];
      reviews.add(Review(
        userName: t[0] as String,
        avatarEmoji: t[1] as String,
        avatarColor: t[2] as Color,
        comment: t[3] as String,
        createdAt:
            now.subtract(Duration(days: t[4] as int, hours: t[5] as int)),
        rating: ratings[i],
      ));
    }
    appState.seedReviews(c.id, reviews);
  }
}