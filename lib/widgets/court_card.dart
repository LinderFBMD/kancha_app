import 'dart:io'; // <-- IMPORTANTE PARA LEER FOTOS LOCALES
import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../core/formatters.dart';
import '../models/court.dart';
import '../state/app_state.dart';

/// Con menos reseñas que esto se muestra "Nuevo" en vez de la nota.
const int kMinReviewsToShowRating = 3;

class CourtCard extends StatelessWidget {
  final Court court;
  final VoidCallback onBook;

  const CourtCard({
    super.key,
    required this.court,
    required this.onBook,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final rating = appState.averageFor(court.id, fallback: court.rating);
        final reviewCount = appState.reviewsCountFor(court.id);
        final sportsText = court.sports.join(' · ');
        final fieldCount = court.fields.length;
        final showRating = reviewCount >= kMinReviewsToShowRating;

        // Validación para saber si es foto local o de internet
        final bool isLocalImage = court.imageUrl.startsWith('/') || court.imageUrl.startsWith('file:');

        Widget imageWidget;

        if (isLocalImage) {
          imageWidget = Image.file(
            File(court.imageUrl),
            height: 140,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              height: 140,
              width: double.infinity,
              color: KColors.primaryLight,
              alignment: Alignment.center,
              child: Text(court.emoji, style: const TextStyle(fontSize: 48)),
            ),
          );
        } else {
          imageWidget = Image.network(
            court.imageUrl,
            height: 140,
            width: double.infinity,
            fit: BoxFit.cover,
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return Container(
                height: 140,
                color: KColors.primaryLight,
                child: const Center(
                  child: CircularProgressIndicator(color: KColors.primary),
                ),
              );
            },
            errorBuilder: (context, error, stackTrace) => Container(
              height: 140,
              width: double.infinity,
              color: KColors.primaryLight,
              alignment: Alignment.center,
              child: Text(court.emoji, style: const TextStyle(fontSize: 48)),
            ),
          );
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          decoration: BoxDecoration(
            color: KColors.card,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.soft(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  imageWidget, // <-- AQUI SE USA EL WIDGET VALIDADO
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: KColors.primary.soft(0.92),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        sportsText,
                        style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.soft(0.55),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: showRating
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.star_rounded, color: Colors.amber, size: 14),
                                const SizedBox(width: 3),
                                Text(rating.toStringAsFixed(1), style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                                const SizedBox(width: 4),
                                Text('($reviewCount)', style: const TextStyle(color: Colors.white70, fontSize: 10.5, fontWeight: FontWeight.w500)),
                              ],
                            )
                          : const Text('Nuevo', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(14.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      court.sede,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: KColors.textDark),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.location_on, size: 15, color: KColors.textMuted),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '${court.direccion}, ${court.ciudad}',
                            style: const TextStyle(color: KColors.textMuted, fontSize: 13),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '$fieldCount ${fieldCount == 1 ? "cancha" : "canchas"}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Desde ${money(court.minPrice)} / hora',
                                style: const TextStyle(color: KColors.primaryDark, fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10)),
                          onPressed: onBook,
                          child: const Text('Reservar'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}