import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../widgets/opening_hours.dart';
import '../widgets/place_types_tags.dart';
import '../widgets/photo_slider.dart';
import '../widgets/rating_trend.dart';
import '../widgets/save_place_button.dart';
import './saved_places_page.dart';
import '../services/place_more_details.dart';

class PlaceDetailsPage extends StatefulWidget {
  final Map<dynamic, dynamic> place;

  const PlaceDetailsPage({super.key, required this.place});

  @override
  State<PlaceDetailsPage> createState() => _PlaceDetailsPageState();
}

class _PlaceDetailsPageState extends State<PlaceDetailsPage> {
  Map<String, dynamic>? details;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _fetchDetails();
  }

  Future<void> _fetchDetails() async {
    final placeId = widget.place['place_id'];
    if (placeId == null) {
      setState(() => loading = false);
      return;
    }
    try {
      final result = await PlaceDetailsService.fetchPlaceDetails(placeId);

      setState(() {
        details = result;
        loading = false;
      });
    } catch (e) {
      setState(() => loading = false);
    }
  }

  void _openNavigation() async {
    final lat = widget.place['lat'];
    final lng = widget.place['lng'];

    final url = Uri.parse('google.navigation:q=$lat,$lng&mode=d');

    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else {
      final fallback = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng');
      await launchUrl(fallback, mode: LaunchMode.externalApplication);
    }
  }

  String priceLevelToText(int? level) {
    if(level != null) {
      return("\$" * (level + 1));
    }
    return "Brak danych o cenach w tym miejscu 😞";
  }

  double getRecentReviews(List<dynamic> reviews,
  {double percentage = 0.20}) {
    if(reviews.isEmpty) return -1;
    int count = (reviews.length * percentage).round().clamp(1, reviews.length);

    final lastReviews = reviews.take(count).toList();
    final lastReviewsAvg = lastReviews.fold<double>(
      0.0,
          (sum, r) => sum + ((r['rating'] ?? 0) as num).toDouble(),
    ) / lastReviews.length;
    final rating = details?['rating'] as double;

    return lastReviewsAvg - rating;
  }



  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.place['name'] ?? 'Szczegóły'),
        actions: [
          IconButton(
            icon: Icon(
              Icons.bookmarks_outlined,
              color: theme.colorScheme.primary,
            ),
            tooltip: "Zapisane miejsca",
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SavedPlacesPage()),
              );
            },
          ),
          IconButton(
            icon: Icon(
                Icons.navigation,
                color: theme.colorScheme.primary,
          ),
            onPressed: _openNavigation,
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : details == null
          ? const Center(child: Text("Brak dodatkowych danych"))
          : _buildContent(),
    );
  }

  Widget _buildContent() {
    final theme = Theme.of(context);
    final reviews = details!['reviews'] as List<dynamic>? ?? [];
    final priceLevel = details!['price_level'];
    final photos = details?['photos'] as List<dynamic>? ?? [];
    final weekdayText = (details?['opening_hours']?['weekday_text'] as List<dynamic>?)
        ?.map((e) => e.toString())
        .toList() ??
        [];
    final types = (details?['types'] as List<dynamic>?)
        ?.map((e) => e.toString())
        .toList() ??
        [];
    final ratingTrade = getRecentReviews(reviews);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  details!['name'],
                  style: theme.textTheme.headlineSmall!.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Icon(Icons.star, color: theme.colorScheme.primary, size: 20),
              const SizedBox(width: 4),
              Text(
                details!['rating'].toString(),
                style: theme.textTheme.bodyMedium!.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              )
            ],
          ),
          const SizedBox(height: 5),

          Row(
            children: [
              Icon(Icons.location_on_outlined,
                  color: theme.colorScheme.primary, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  details!['formatted_address'] ?? '',
                  style: theme.textTheme.bodyMedium!.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),

              SavePlaceButton(place: widget.place),
            ],
          ),

          const SizedBox(height: 10),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceVariant,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              priceLevelToText(priceLevel),
              style: theme.textTheme.bodyMedium!.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 10),

          RatingTrendIndicator(trendValue: ratingTrade),
          const SizedBox(height: 10),

          const SizedBox(height: 20),
          PlaceTypesTags(types: types),

          const SizedBox(height: 20),
          OpeningHoursSection(weekdayText: weekdayText),
          const SizedBox(height: 10),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
                ),
                onPressed: _openNavigation,
                icon: Icon(Icons.navigation, color: theme.colorScheme.onPrimary),
                label: Text(
                  "Nawiguj",
                  style: TextStyle(color: theme.colorScheme.onPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          PhotoSlider(photos: photos),
          const SizedBox(height: 20),

          const Text(
            "Najpopularniejsze opinie",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),

          if (reviews.isEmpty)
            const Text("Brak recenzji"),

          ...reviews.take(5).map(
                (review) => Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  Row(
                    children: [
                      Icon(Icons.person_outline,
                          size: 22, color: theme.colorScheme.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          review['author_name'] ?? '',
                          style: theme.textTheme.titleSmall!.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 6),

                  Row(
                    children: [
                      Icon(Icons.star, size: 18, color: theme.colorScheme.primary),
                      const SizedBox(width: 4),
                      Text(
                        review['rating'].toString(),
                        style: theme.textTheme.bodyMedium!
                            .copyWith(fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  Text(
                    review['text'] ?? '',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }
}
