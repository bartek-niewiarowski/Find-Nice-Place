import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';

class PlaceDetailsService {
  static Future<Map<String, dynamic>?> fetchPlaceDetails(
      String placeId, {
        String language = 'pl',
      }) async {
    final url = Uri.parse(
      'https://maps.googleapis.com/maps/api/place/details/json'
          '?place_id=$placeId'
          '&fields=name,rating,user_ratings_total,formatted_address,formatted_phone_number,'
          'international_phone_number,opening_hours,photos,geometry,url,website,price_level,'
          'reviews,business_status,types'
          '&language=$language'
          '&key=$googleApiKey',
    );

    final response = await http.get(url);

    if (response.statusCode != 200) {
      return null;
    }

    final data = json.decode(response.body) as Map<String, dynamic>;
    return data['result'] as Map<String, dynamic>?;
  }
}
