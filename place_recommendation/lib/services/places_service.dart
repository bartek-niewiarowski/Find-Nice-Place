import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import '../config.dart';

class PlacesService {
  static Future<List<Map<String, dynamic>>> fetchPlaces({
    required Position position,
    required String type,
    required String categoryLabel,
    double radius = 500,
    double minRating = 0,
    bool onlyOpenNow = false,
    required String sortBy,
    List<String> cuisineKeyword = const [],
  })
  async {
    final openNowParam = onlyOpenNow ? '&opennow=true' : '';
    final List<Map<String, dynamic>> allResults = [];

    for (final kw in cuisineKeyword) {
      final keywordParam =
      kw.isNotEmpty ? '&keyword=${Uri.encodeComponent(kw)}' : '';
      final url = Uri.parse(
        'https://maps.googleapis.com/maps/api/place/nearbysearch/json'
            '?location=${position.latitude},${position.longitude}'
            '&radius=${radius.toInt()}'
            '&rankby=prominence'
            '${type.isNotEmpty ? '&type=$type' : ''}'
            '$keywordParam'
            '$openNowParam'
            '&key=$googleApiKey',
      );

      final response = await http.get(url);
      if (response.statusCode != 200) return [];

      final data = json.decode(response.body);
      final results = List<Map<String, dynamic>>.from(data['results'] ?? []);

      allResults.addAll(results);
    }

    final uniqueResults = <String, Map<String, dynamic>>{};
    for (final place in allResults) {
      final pid = place['place_id'];
      if (pid != null) uniqueResults[pid] = place;
    }

    final deduped = uniqueResults.values.toList();


    final List<Map<String, dynamic>> processedResults = deduped.map((place) {
      final lat = (place['geometry']?['location']?['lat'] ?? 0).toDouble();
      final lng = (place['geometry']?['location']?['lng'] ?? 0).toDouble();

      final distanceMeters = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        lat,
        lng,
      );

      return {
        'name': place['name'] ?? 'Nieznane miejsce',
        'category': type.isNotEmpty
            ? categoryLabel
            : (place['types'] != null && place['types'].isNotEmpty
            ? place['types'][0]
            : 'Miejsce'),
        'desc': place['vicinity'] ?? '',
        'rating': (place['rating']?.toString() ?? 'Brak oceny'),
        'userRatings': (place['user_ratings_total']?.toString() ?? '0'),
        'openNow': place['opening_hours']?['open_now'] == true,
        'distance': distanceMeters,
        'place_id': place['place_id'],
        'lat': lat,
        'lng': lng,
        'priceLevel': place['price_level'],
      };
    }).toList();


    processedResults.removeWhere((place) {
      final rating = double.tryParse(place['rating'].toString()) ?? 0.0;
      return rating < minRating;
    });


    if (sortBy == 'Ocena') {
      processedResults.sort((a, b) {
        final ratingA = double.tryParse(a['rating'].toString()) ?? 0.0;
        final ratingB = double.tryParse(b['rating'].toString()) ?? 0.0;
        return ratingB.compareTo(ratingA); // malejąco
      });
    } else if (sortBy == 'Odległość') {
      processedResults.sort((a, b) {
        final distA = (a['distance'] ?? 0).toDouble();
        final distB = (b['distance'] ?? 0).toDouble();
        return distA.compareTo(distB); // rosnąco
      });
    }


    return processedResults.take(100).toList();
  }
}
