import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/mcp_recommendation.dart';

class BestPlaceRecommendationDialog extends StatelessWidget {
  final Map<String, dynamic> place;
  final McpRecommendation recommendation;

  const BestPlaceRecommendationDialog({
    super.key,
    required this.place,
    required this.recommendation,
  });

  void _openNavigation(BuildContext context) async {
    final lat = place['lat'];
    final lng = place['lng'];

    if (lat == null || lng == null) return;

    final url = Uri.parse('google.navigation:q=$lat,$lng&mode=d');

    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else {
      final fallback = Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng',
      );
      await launchUrl(fallback, mode: LaunchMode.externalApplication);
    }
  }

  String priceLevelToText(int? level) {
    if (level != null) return "\$" * (level + 1);
    return "Brak danych o cenach";
  }

  String formatDistance(dynamic meters) {
    if (meters == null) return "—";
    final m = (meters is num) ? meters.toDouble() : double.tryParse(meters.toString());
    if (m == null) return "—";
    if (m < 1000) return "${m.toStringAsFixed(0)} m";
    return "${(m / 1000).toStringAsFixed(1)} km";
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final rating = place['rating'];
    final distance = formatDistance(place['distance'] ?? place['distance_m']);
    final openNow = place['openNow'] == true || place['open_now'] == true;
    final priceLevel = place['price_level'] ?? place['priceLevel'] ?? place['price'];

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              /// Header
              Row(
                children: [
                  Expanded(
                    child: Text(
                      "Nasza Rekomendacja",
                      style: theme.textTheme.titleLarge!.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              /// Nazwa + Raiting
              Row(
                children: [
                  Expanded(
                    child: Text(
                      place['name'] ?? recommendation.placeId,
                      style: theme.textTheme.headlineSmall!.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Icon(Icons.star, color: theme.colorScheme.primary, size: 20),
                  const SizedBox(width: 4),
                  Text(
                    rating?.toString() ?? "—",
                    style: theme.textTheme.bodyMedium!.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 6),

              /// Tagi
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _InfoChip(
                    icon: Icons.route,
                    text: distance,
                  ),
                  _InfoChip(
                    icon: openNow ? Icons.lock_open : Icons.lock_outline,
                    text: openNow ? "Otwarte teraz" : "Zamknięte",
                  ),
                  _InfoChip(
                    icon: Icons.attach_money,
                    text: priceLevelToText(priceLevel),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              /// Uzasadnienie
              Text(
                "Dlaczego to miejsce?",
                style: theme.textTheme.titleSmall!.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                recommendation.reason ?? "—",
                style: theme.textTheme.bodyMedium,
              ),

              const SizedBox(height: 20),

              /// Nawigacja
              Center(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 20,
                    ),
                  ),
                  onPressed: () => _openNavigation(context),
                  icon: Icon(Icons.navigation, color: theme.colorScheme.onPrimary),
                  label: Text(
                    "Nawiguj",
                    style: TextStyle(color: theme.colorScheme.onPrimary),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoChip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceVariant,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.primary),
          const SizedBox(width: 6),
          Text(
            text,
            style: theme.textTheme.bodyMedium!.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

