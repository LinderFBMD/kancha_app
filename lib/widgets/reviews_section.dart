import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../core/formatters.dart';
import '../models/court.dart';
import '../models/review.dart';
import '../state/app_state.dart';

class ReviewsSection extends StatelessWidget {
  final Court court;
  const ReviewsSection({super.key, required this.court});

  static Widget _stars(double rating, {double size = 14}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final filled = i < rating.floor();
        final half = !filled && i < rating;
        return Icon(
          half
              ? Icons.star_half_rounded
              : (filled ? Icons.star_rounded : Icons.star_outline_rounded),
          size: size,
          color: Colors.amber,
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final reviews = appState.reviewsFor(court.id);
        final avg = appState.averageFor(court.id, fallback: court.rating);
        final dist = appState.distributionFor(court.id);
        final count = reviews.length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.soft(0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: KColors.primaryLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.star_rounded,
                            color: KColors.primary, size: 20),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Calificaciones y reseñas',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: KColors.textDark,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Column(
                        children: [
                          Text(
                            avg.toStringAsFixed(1),
                            style: const TextStyle(
                              fontSize: 42,
                              fontWeight: FontWeight.w800,
                              color: KColors.textDark,
                              height: 1,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _stars(avg, size: 16),
                          const SizedBox(height: 4),
                          Text(
                            '$count ${count == 1 ? "reseña" : "reseñas"}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: KColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          children: List.generate(5, (i) {
                            final star = 5 - i;
                            final pct = dist[i];
                            return Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 2),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 10,
                                    child: Text(
                                      '$star',
                                      style: const TextStyle(
                                          fontSize: 11,
                                          color: KColors.textMuted),
                                    ),
                                  ),
                                  const Icon(Icons.star_rounded,
                                      size: 11, color: Colors.amber),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(4),
                                      child: LinearProgressIndicator(
                                        value: pct / 100,
                                        minHeight: 6,
                                        backgroundColor:
                                            Colors.grey.shade200,
                                        valueColor:
                                            const AlwaysStoppedAnimation(
                                                Colors.amber),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  SizedBox(
                                    width: 30,
                                    child: Text(
                                      '$pct%',
                                      textAlign: TextAlign.right,
                                      style: const TextStyle(
                                          fontSize: 10.5,
                                          color: KColors.textMuted),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ),
                      ),
                    ],
                  ),
                  if (reviews.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const Divider(height: 1, color: KColors.border),
                    const SizedBox(height: 12),
                    for (int i = 0; i < reviews.length; i++)
                      _reviewTile(reviews[i],
                          isLast: i == reviews.length - 1),
                  ] else ...[
                    const SizedBox(height: 16),
                    const Divider(height: 1, color: KColors.border),
                    const SizedBox(height: 12),
                    const Text(
                      'Aún no hay reseñas. ¡Sé el primero en opinar después de jugar!',
                      style: TextStyle(
                          color: KColors.textMuted, fontSize: 12.5),
                    ),
                  ],
                ],
              ),
            ),
            // AQUÍ SE ELIMINÓ EL _AddReviewCard PARA QUE NO SE PUEDA ESCRIBIR DESDE AQUÍ
          ],
        );
      },
    );
  }

  Widget _reviewTile(Review r, {bool isLast = false}) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: r.avatarColor,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(r.avatarEmoji, style: const TextStyle(fontSize: 17)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        r.userName,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: KColors.textDark,
                        ),
                      ),
                    ),
                    Text(
                      relativeTime(r.createdAt),
                      style: const TextStyle(
                          fontSize: 11, color: KColors.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                _stars(r.rating, size: 12),
                const SizedBox(height: 5),
                Text(
                  r.comment,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: KColors.textDark,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}