import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../screens/place_details_page.dart';
import './save_place_button.dart';
import '../services/place_more_details.dart';

class PlaceTile extends StatefulWidget {
  final Map<dynamic, dynamic> place;

  const PlaceTile({super.key, required this.place});

  @override
  State<PlaceTile> createState() => _PlaceTileState();
}

class _PlaceTileState extends State<PlaceTile> with TickerProviderStateMixin {
  bool expanded = false;

  Map<String, dynamic>? details;
  bool loadingDetails = false;

  @override
  void initState() {
    super.initState();
    _fetchDetailsForTile();
  }

  Future<void> _fetchDetailsForTile() async {
    final placeId = widget.place['place_id'];
    if (placeId == null) return;

    setState(() => loadingDetails = true);
    try {
      final result = await PlaceDetailsService.fetchPlaceDetails(placeId);
      if (!mounted) return;
      setState(() {
        details = result;
        loadingDetails = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loadingDetails = false);
    }
  }

  void _toggleExpanded() {
    setState(() => expanded = !expanded);
  }

  void _openNavigation() async {
    final lat = widget.place['lat'];
    final lng = widget.place['lng'];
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

  double getRecentReviews(List<dynamic> reviews, {double percentage = 0.20}) {
    if (reviews.isEmpty) return -1;

    int count = (reviews.length * percentage).round().clamp(1, reviews.length);

    final lastReviews = reviews.take(count).toList();
    final lastReviewsAvg = lastReviews.fold<double>(
      0.0,
          (sum, r) => sum + ((r['rating'] ?? 0) as num).toDouble(),
    ) /
        lastReviews.length;

    final ratingNum = details?['rating'];
    final rating = ratingNum is num ? ratingNum.toDouble() : 0.0;

    return lastReviewsAvg - rating;
  }

  Widget _trendMini(num trendValue, ThemeData theme) {
    // trendValue: ostatnie_recenzje_avg - overall_rating
    if (trendValue == -1) return const SizedBox.shrink();

    final abs = trendValue.abs();
    if (abs < 0.01) return const SizedBox.shrink();

    final up = trendValue > 0;
    final icon = up ? Icons.trending_up : Icons.trending_down;
    final color = up ? Colors.green : Colors.red;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 2),
        Text(
          "${up ? "+" : "-"}${abs.toStringAsFixed(2)}",
          style: theme.textTheme.bodySmall?.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  String formatPriceLevel(dynamic level) {
    if (level == null) return "Brak danych";
    final intVal = level is int ? level : int.tryParse(level.toString()) ?? 0;
    if (intVal <= 0) return "\$";
    return "\$" * (intVal + 1);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final reviews = details?['reviews'] as List<dynamic>? ?? const [];
    final trendValue = details == null ? -1 : getRecentReviews(reviews);
    final priceText = formatPriceLevel(details?['price_level'] ?? widget.place['price_level']);

    final address = (details?['formatted_address'] ??
        widget.place['address'] ??
        widget.place['formatted_address'])
        ?.toString();

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          ListTile(
            leading: Icon(Icons.place, color: theme.colorScheme.primary),

            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PlaceDetailsPage(place: widget.place),
                ),
              );
            },

            // zapis + strzałka rozwijania
            trailing: SizedBox(
              width: 44,
              height: 56,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SavePlaceButton(place: widget.place),
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: InkWell(
                      onTap: _toggleExpanded,
                      child: AnimatedRotation(
                        duration: const Duration(milliseconds: 150),
                        turns: expanded ? 0.5 : 0.0,
                        child: Icon(
                          Icons.keyboard_arrow_down,
                          size: 22,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            title: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.place['name'] ?? '',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 6),

                if (widget.place['rating'] != 'Brak oceny')
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.star,
                          size: 16, color: theme.colorScheme.primary),
                      SizedBox(
                        width: 32,
                        child: Text(
                          widget.place['rating']?.toString() ?? '',
                          style: const TextStyle(fontSize: 14),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      if (loadingDetails)
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else
                        _trendMini(trendValue, theme),
                    ],
                  ),
              ],
            ),

            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${widget.place['category']} · ${formatPriceLevel(details?['price_level'] ?? widget.place['price_level'])}',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.location_on_outlined,
                        size: 16, color: Colors.grey[600]),
                    Text(
                      widget.place['distance'] != null
                          ? (widget.place['distance'] as double) >= 1000
                          ? '${((widget.place['distance'] as double) / 1000).toStringAsFixed(1)} km od Ciebie'
                          : '${(widget.place['distance'] as double).toStringAsFixed(0)} m od Ciebie'
                          : '',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Icon(
                      widget.place['openNow'] == true
                          ? Icons.check_circle_outline
                          : Icons.cancel_outlined,
                      size: 16,
                      color: widget.place['openNow'] == true
                          ? Colors.green
                          : Colors.red,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      widget.place['openNow'] == true ? 'Otwarte' : 'Zamknięte',
                      style: TextStyle(
                        color: widget.place['openNow'] == true
                            ? Colors.green
                            : Colors.red,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            isThreeLine: true,
          ),

          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeInOut,
            child: expanded
                ? Column(
              children: [
                Divider(height: 1, color: theme.colorScheme.outlineVariant),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.location_on_outlined,
                          size: 18, color: theme.colorScheme.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          (address == null || address.isEmpty)
                              ? (loadingDetails
                              ? "Ładowanie adresu…"
                              : "Brak adresu")
                              : address,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton.icon(
                        onPressed: _openNavigation,
                        icon: Icon(
                          Icons.navigation,
                          size: 18,
                          color: theme.colorScheme.primary,
                        ),
                        label: Text(
                          "Nawiguj",
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}
